import { ChangeDetectionStrategy, ChangeDetectorRef, Component, OnInit } from '@angular/core';
import { CommonModule } from '@angular/common';
import { HttpErrorResponse } from '@angular/common/http';
import { ActivatedRoute, Router, RouterLink } from '@angular/router';
import { MessageService } from 'primeng/api';
import { ButtonModule } from 'primeng/button';
import { forkJoin } from 'rxjs';
import { BookingService } from '@features/bookings/booking.service';
import { UserService } from '@features/users/user.service';
import { Booking } from '@models/booking.model';
import { User } from '@models/user.model';
import { BackButtonComponent } from '@shared/ui/back-button/back-button.component';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { getBookingStatusLabel, isActiveVisit } from '@shared/util/booking-status.util';
import { formatBookingTimeRange } from '@shared/util/booking-time.util';
import { extractErrorMessage } from '@shared/util/error-message.util';

/** Admin: one account with all its data and bookings. */
@Component({
  selector: 'app-user-details',
  imports: [CommonModule, RouterLink, ButtonModule, BackButtonComponent, LoadingSpinnerComponent],
  templateUrl: './user-details.component.html',
  styleUrl: './user-details.component.css',
  changeDetection: ChangeDetectionStrategy.Eager
})
export class UserDetailsComponent implements OnInit {
  user: User | null = null;
  bookings: Booking[] = [];
  loading = true;
  readonly formatTime = formatBookingTimeRange;

  constructor(
    private route: ActivatedRoute,
    private router: Router,
    private userService: UserService,
    private bookingService: BookingService,
    private messageService: MessageService,
    private changes: ChangeDetectorRef
  ) {}

  ngOnInit(): void {
    const id = Number(this.route.snapshot.paramMap.get('userId'));
    forkJoin({ user: this.userService.getById(id), bookings: this.bookingService.getAllBookingsByUserId(id) }).subscribe({
      next: ({ user, bookings }) => {
        this.user = user;
        this.bookings = [...bookings].sort((a, b) => b.startTime.localeCompare(a.startTime));
        this.loading = false;
        this.changes.markForCheck();
      },
      error: (err: HttpErrorResponse) => {
        this.loading = false;
        this.messageService.add({ key: 'main', severity: 'error', summary: $localize`Fehler`,
          detail: extractErrorMessage(err, $localize`Der Benutzer konnte nicht geladen werden.`) });
        this.changes.markForCheck();
      }
    });
  }

  get name(): string {
    return [this.user?.firstName, this.user?.lastName].filter(Boolean).join(' ') || this.user?.email || '';
  }

  get address(): string {
    const u = this.user;
    return u?.street ? [u.street, [u.plz, u.city].filter(Boolean).join(' '), u.country].filter(Boolean).join(', ') : $localize`Keine Angabe`;
  }

  isActive(booking: { status: string; checkedInAt?: string | null; checkedOutAt?: string | null }): boolean {
    return isActiveVisit(booking.status, booking);
  }

  status(booking: Booking): string {
    return getBookingStatusLabel(booking.status, booking);
  }

  back(): void {
    this.router.navigateByUrl(history.state?.returnUrl ?? '/admin-dashboard/users');
  }
}
