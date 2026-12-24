import { ChangeDetectionStrategy, Component, OnInit, inject } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { FormBuilder, FormsModule, ReactiveFormsModule, Validators } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { MessageService } from 'primeng/api';
import { ButtonModule } from 'primeng/button';
import { DialogModule } from 'primeng/dialog';
import { InputTextModule } from 'primeng/inputtext';
import { SelectModule } from 'primeng/select';
import { Observable, finalize } from 'rxjs';
import { AdminOpsService, LockOverview, LockStatus } from '@features/admin/admin-ops.service';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { extractErrorMessage } from '@shared/util/error-message.util';
import { PATTERNS } from '@shared/util/validation-patterns';

/** "Schlösser": every Nuki lock with state, battery, codes and its cube; locks are added, edited and deleted here. */
@Component({
  selector: 'app-locks-view',
  imports: [ButtonModule, DialogModule, InputTextModule, SelectModule, FormsModule, ReactiveFormsModule, RouterLink, LoadingSpinnerComponent],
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

  /** The popup to add or edit a lock, and the lock whose deletion is being confirmed. */
  readonly lockForm = inject(FormBuilder).group({
    smartlockId: ['', [Validators.required, Validators.pattern(PATTERNS.positiveInteger), Validators.max(Number.MAX_SAFE_INTEGER)]],
    studioId: [null as number | null]
  });
  dialogVisible = false;
  /** The lock being edited; null while adding one. */
  editing: LockStatus | null = null;
  cubeOptions: { id: number; name: string }[] = [];
  submitted = false;
  confirming: number | null = null;
  busy = false;

  readonly addHeader = $localize`Schloss hinzufügen`;
  readonly editHeader = $localize`Schloss bearbeiten`;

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

  openAdd(): void {
    this.open(null, '', null, this.overview?.freeCubes ?? []);
  }

  /** The pencil of a card. A lock that is only in Nuki is not ours yet: editing it adds it. */
  openEdit(lock: LockStatus): void {
    const ours = lock.cubes.length > 0 || !!lock.spare;
    this.open(ours ? lock : null, String(lock.smartlockId), lock.cubes[0]?.id ?? null, [...lock.cubes, ...this.overview?.freeCubes ?? []]);
  }

  private open(lock: LockStatus | null, smartlockId: string, studioId: number | null, cubes: { id: number; name: string }[]): void {
    this.editing = lock;
    this.cubeOptions = cubes;
    // A new lock needs a cube; a spare one may stay without.
    const cube = this.lockForm.controls.studioId;
    cube.setValidators(lock ? [] : [Validators.required]);
    this.lockForm.reset({ smartlockId, studioId });
    cube.updateValueAndValidity();
    this.submitted = false;
    this.dialogVisible = true;
  }

  saveLock(): void {
    this.submitted = true;
    if (this.lockForm.invalid) return;
    const { studioId, smartlockId: id } = this.lockForm.getRawValue();
    const smartlockId = Number(id);
    const request = this.editing
      ? this.ops.updateLock(this.editing.smartlockId, smartlockId, studioId)
      : this.ops.addLock(smartlockId, studioId!);
    this.change(request, $localize`Das Schloss konnte nicht gespeichert werden.`);
  }

  unassignLock(lock: LockStatus): void {
    this.change(this.ops.unassignLock(lock.smartlockId), $localize`Die Zuweisung konnte nicht aufgehoben werden.`);
  }

  deleteLock(lock: LockStatus): void {
    this.change(this.ops.deleteLock(lock.smartlockId), $localize`Das Schloss konnte nicht gelöscht werden.`);
  }

  private change(request: Observable<string>, fallback: string): void {
    if (this.busy) return;
    this.busy = true;
    request.pipe(finalize(() => this.busy = false)).subscribe({
      next: message => {
        this.confirming = null;
        this.dialogVisible = false;
        this.done(message);
      },
      error: (err: HttpErrorResponse) => this.failed(err, fallback)
    });
  }

  private done(message: string): void {
    this.messages.add({ key: 'main', severity: 'success', summary: $localize`Erfolgreich`, detail: message });
    this.load();
  }

  private failed(err: HttpErrorResponse, fallback: string): void {
    this.messages.add({ key: 'main', severity: 'error', summary: $localize`Fehler`, detail: extractErrorMessage(err, fallback) });
  }

  /** What needs attention, most urgent first; empty = fine. */
  warnings(lock: LockStatus): string[] {
    const warnings: string[] = [];
    if (!lock.known) warnings.push($localize`Nuki kennt dieses Schloss nicht. Entferne es und füge es mit der richtigen ID hinzu`);
    if (lock.online === false) warnings.push($localize`Offline: neue Codes erreichen das Schloss nicht`);
    if (lock.batteryCritical) warnings.push($localize`Batterie fast leer`);
    if (lock.failedRemovals > 0) warnings.push($localize`${lock.failedRemovals}:failedRemovals: Code(s) ließen sich nicht entfernen. In der Nuki-App prüfen`);
    if (lock.known && lock.cubes.length === 0) warnings.push($localize`Keinem Cube zugeordnet`);
    return warnings;
  }
}
