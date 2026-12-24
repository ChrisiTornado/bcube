import { ChangeDetectionStrategy, Component, OnInit, inject } from '@angular/core';
import { DatePipe, NgTemplateOutlet } from '@angular/common';
import { RouterLink } from '@angular/router';
import { ButtonModule } from 'primeng/button';
import { finalize } from 'rxjs';
import { AdminOpsService, AuditEntry } from '@features/admin/admin-ops.service';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { PagerComponent } from '@shared/ui/pager/pager.component';

/** "Protokoll": what admins changed (studios, users, refunds, vouchers, incidents, cancellations). */
@Component({
  selector: 'app-audit-view',
  imports: [ButtonModule, RouterLink, NgTemplateOutlet, DatePipe, LoadingSpinnerComponent, PagerComponent],
  templateUrl: './audit-view.component.html',
  styleUrl: './audit-view.component.css',
  changeDetection: ChangeDetectionStrategy.Eager
})
export class AuditViewComponent implements OnInit {
  private readonly ops = inject(AdminOpsService);

  entries: AuditEntry[] = [];
  page = 0;
  totalPages = 0;
  loading = true;
  loadError = false;

  ngOnInit(): void {
    this.loadPage(0);
  }

  loadPage(page: number): void {
    this.loading = true;
    this.loadError = false;
    this.ops.getAudit(page)
      .pipe(finalize(() => this.loading = false))
      .subscribe({
        next: result => {
          this.entries = result.content;
          this.page = page;
          this.totalPages = result.totalPages;
        },
        error: () => this.loadError = true
      });
  }

  /** Where an entry leads; null when there is nothing left to show (deleted). */
  link(entry: AuditEntry): unknown[] | null {
    if (entry.action.endsWith('_DELETED')) return null;
    const page = (name: string) => ['/admin-dashboard', name];
    const one = (name: string) => entry.targetId ? [...page(name), entry.targetId] : null;
    switch (entry.targetType) {
      case 'INCIDENT': return one('incidents');
      case 'BOOKING': return one('booking-details');
      case 'USER': return one('users');
      case 'STUDIO': return one('studio-details');
      case 'VOUCHER': return page('vouchers');
      case 'LOCK': return page('locks');
      default: return null;
    }
  }

  /** The icon per kind of target. */
  icon(entry: AuditEntry): string {
    switch (entry.targetType) {
      case 'STUDIO': return 'pi pi-building';
      case 'USER': return 'pi pi-user';
      case 'BOOKING': return 'pi pi-calendar';
      case 'VOUCHER': return 'pi pi-ticket';
      case 'INCIDENT': return 'pi pi-exclamation-triangle';
      default: return 'pi pi-history';
    }
  }

  /** Who did it: the name, a deleted account's id, or the system. */
  actorLabel(entry: { actorName?: string | null; actorId?: number | null }): string {
    if (entry.actorName) return entry.actorName;
    return entry.actorId ? $localize`Konto #${entry.actorId}:id: (gelöscht)` : $localize`System`;
  }
}
