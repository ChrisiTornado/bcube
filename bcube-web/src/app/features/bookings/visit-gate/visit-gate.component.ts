import { ChangeDetectionStrategy, ChangeDetectorRef, Component, OnDestroy, OnInit, ViewChild } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { MessageService } from 'primeng/api';
import { AuthService } from '@core/services/auth.service';
import { RulesService } from '@core/services/rules.service';
import { BookingService } from '@features/bookings/booking.service';
import { ConditionReportDialogComponent } from '@features/bookings/condition-report/condition-report-dialog.component';
import { ConditionReport } from '@models/requests/booking/condition-report';
import { PendingVisit } from '@models/responses/booking/pending-visit';
import { extractErrorMessage } from '@shared/util/error-message.util';

const POLL_MS = 15_000;

/**
 * Sits in the customer shell and asks the server whether a check-in (the code was entered at the
 * door) or a check-out (the time is up) is due. If so, the report opens and stays until it is sent.
 */
@Component({
  selector: 'app-visit-gate',
  imports: [ConditionReportDialogComponent],
  template: `
    <app-condition-report-dialog [visible]="!!pending" [locked]="true" [checkOut]="pending?.step === 'CHECK_OUT'"
      [subtitle]="pending?.studioName ?? ''" [maxImages]="rulesService.booking?.incidentMaxImages ?? 0"
      [saving]="saving" (submitted)="send($event)" />
  `,
  changeDetection: ChangeDetectionStrategy.Eager
})
export class VisitGateComponent implements OnInit, OnDestroy {
  @ViewChild(ConditionReportDialogComponent) dialog?: ConditionReportDialogComponent;

  pending: PendingVisit | null = null;
  saving = false;
  private timer?: ReturnType<typeof setInterval>;
  private readonly onVisible = () => { if (document.visibilityState === 'visible') this.check(); };

  constructor(
    private authService: AuthService,
    private bookingService: BookingService,
    private messageService: MessageService,
    private changes: ChangeDetectorRef,
    readonly rulesService: RulesService
  ) {}

  ngOnInit(): void {
    this.check();
    this.timer = setInterval(() => this.check(), POLL_MS);
    document.addEventListener('visibilitychange', this.onVisible);
  }

  ngOnDestroy(): void {
    clearInterval(this.timer);
    document.removeEventListener('visibilitychange', this.onVisible);
  }

  check(): void {
    const user = this.authService.isAuthenticated() ? this.authService.getUser() : null;
    if (!user || this.authService.isAdmin(user)) {
      this.pending = null;
      return;
    }
    if (this.saving) return;
    this.bookingService.getPendingVisit().subscribe({
      next: pending => {
        // Another step than the one shown: the form starts empty.
        if (this.pending && (pending?.bookingId !== this.pending.bookingId || pending?.step !== this.pending.step)) {
          this.dialog?.reset();
        }
        this.pending = pending ?? null;
        this.changes.markForCheck();
      },
      // Offline or signed out meanwhile: the next round tries again.
      error: () => {}
    });
  }

  send(report: ConditionReport): void {
    const pending = this.pending;
    if (!pending || this.saving) return;
    this.saving = true;
    const call = pending.step === 'CHECK_OUT'
      ? this.bookingService.checkOut(pending.bookingId, report)
      : this.bookingService.checkIn(pending.bookingId, report);
    call.subscribe({
      next: res => {
        this.saving = false;
        this.pending = null;
        this.dialog?.reset();
        this.messageService.add({ key: 'main', severity: 'success', summary: $localize`Erfolg`, detail: res.message });
        this.bookingService.visitDone$.next(pending.bookingId);
        this.changes.markForCheck();
      },
      error: (err: HttpErrorResponse) => {
        this.saving = false;
        this.messageService.add({ key: 'main', severity: 'error', summary: $localize`Fehler`,
          detail: extractErrorMessage(err, $localize`Das hat nicht geklappt. Bitte versuche es noch einmal.`) });
        // No longer due (done on another device): the dialog closes.
        this.check();
      }
    });
  }
}
