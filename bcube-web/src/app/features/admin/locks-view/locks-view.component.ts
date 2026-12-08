import { ChangeDetectionStrategy, Component, OnInit, inject } from '@angular/core';
import { RouterLink } from '@angular/router';
import { ButtonModule } from 'primeng/button';
import { finalize } from 'rxjs';
import { AdminOpsService, LockOverview, LockStatus } from '@features/admin/admin-ops.service';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';

/** "Schlösser": every Nuki lock with state, battery, codes, and the cubes that use it. */
@Component({
  selector: 'app-locks-view',
  imports: [ButtonModule, RouterLink, LoadingSpinnerComponent],
  templateUrl: './locks-view.component.html',
  styleUrl: './locks-view.component.css',
  changeDetection: ChangeDetectionStrategy.Eager
})
export class LocksViewComponent implements OnInit {
  private readonly ops = inject(AdminOpsService);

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
