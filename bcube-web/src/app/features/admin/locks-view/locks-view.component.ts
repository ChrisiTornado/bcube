import { ChangeDetectionStrategy, Component, OnInit, inject } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { FormsModule } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { MessageService } from 'primeng/api';
import { ButtonModule } from 'primeng/button';
import { finalize } from 'rxjs';
import { AdminOpsService, LockOverview, LockStatus } from '@features/admin/admin-ops.service';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { extractErrorMessage } from '@shared/util/error-message.util';

/** "Schlösser": every Nuki lock with state, battery, codes, and the cubes that use it. */
@Component({
  selector: 'app-locks-view',
  imports: [ButtonModule, FormsModule, RouterLink, LoadingSpinnerComponent],
  templateUrl: './locks-view.component.html',
  styleUrl: './locks-view.component.css',
  changeDetection: ChangeDetectionStrategy.Eager
})
export class LocksViewComponent implements OnInit {
  private readonly ops = inject(AdminOpsService);
  private readonly messages = inject(MessageService);

  /** The lock whose "open the door" form is shown, its reason, and whether it is being sent. */
  openingLock: number | null = null;
  openReason = '';
  opening = false;

  overview: LockOverview | null = null;
  loading = true;
  loadError = false;

  ngOnInit(): void {
    this.load();
  }

  load(): void {
    this.loading = true;
    this.loadError = false;
    this.ops.getLocks()
      .pipe(finalize(() => this.loading = false))
      .subscribe({ next: overview => this.overview = overview, error: () => this.loadError = true });
  }

  startOpening(lock: LockStatus): void {
    this.openingLock = lock.smartlockId;
    this.openReason = '';
  }

  cancelOpening(): void {
    this.openingLock = null;
  }

  confirmOpening(lock: LockStatus): void {
    const reason = this.openReason.trim();
    if (!reason || this.opening) return;
    this.opening = true;
    this.ops.openLock(lock.smartlockId, reason)
      .pipe(finalize(() => this.opening = false))
      .subscribe({
        next: result => {
          this.openingLock = null;
          this.messages.add({ key: 'main', severity: result.mock ? 'warn' : 'success', summary: $localize`Tür`, detail: result.message });
        },
        error: (err: HttpErrorResponse) => this.messages.add({
          key: 'main', severity: 'error', summary: $localize`Fehler`,
          detail: extractErrorMessage(err, $localize`Die Tür konnte nicht geöffnet werden.`)
        })
      });
  }

  /** What needs attention, most urgent first; empty = fine. */
  warnings(lock: LockStatus): string[] {
    const warnings: string[] = [];
    if (!lock.known) warnings.push($localize`Nuki kennt dieses Schloss nicht – Smartlock-ID im Cube prüfen`);
    if (lock.online === false) warnings.push($localize`Offline – neue Codes erreichen das Schloss nicht`);
    if (lock.batteryCritical) warnings.push($localize`Batterie fast leer`);
    if (lock.failedRemovals > 0) warnings.push($localize`${lock.failedRemovals}:failedRemovals: Code(s) ließen sich nicht entfernen – in der Nuki-App prüfen`);
    if (lock.known && lock.cubes.length === 0) warnings.push($localize`Keinem Cube zugeordnet`);
    return warnings;
  }
}
