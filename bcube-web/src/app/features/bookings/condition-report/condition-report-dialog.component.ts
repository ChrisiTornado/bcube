import { ChangeDetectionStrategy, Component, EventEmitter, Input, Output } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { ButtonModule } from 'primeng/button';
import { DialogModule } from 'primeng/dialog';
import { ConditionReport } from '@models/requests/booking/condition-report';
import { scaleImageToJpeg } from '@shared/util/image-file.util';

/**
 * Check-in or check-out report (same as the app's report screen): "Alles in Ordnung" or
 * "Problem melden" with a description and up to [maxImages] photos (scaled to 1600 px JPEG).
 * The parent sends it and closes the dialog.
 */
@Component({
  selector: 'app-condition-report-dialog',
  imports: [DialogModule, ButtonModule, FormsModule],
  templateUrl: './condition-report-dialog.component.html',
  changeDetection: ChangeDetectionStrategy.Eager,
  styleUrl: './condition-report-dialog.component.css'
})
export class ConditionReportDialogComponent {
  @Input() visible = false;
  @Output() visibleChange = new EventEmitter<boolean>();
  @Input() checkOut = false;
  @Input() maxImages = 0;
  @Input() saving = false;
  /** The dialog cannot be closed; only sending the report gets rid of it (the visit gate). */
  @Input() locked = false;
  /** The cube's name, when the dialog appears on its own. */
  @Input() subtitle = '';
  @Output() submitted = new EventEmitter<ConditionReport>();

  problem: boolean | null = null;
  description = '';
  photos: string[] = [];
  showChoiceError = false;
  showDescriptionError = false;
  addingPhotos = false;

  get title(): string {
    return this.checkOut ? $localize`Auschecken` : $localize`Einchecken`;
  }

  choose(problem: boolean): void {
    this.problem = problem;
    this.showChoiceError = false;
  }

  photoLabel(index: number): string {
    return $localize`Foto ${index + 1}:number:`;
  }

  removePhotoLabel(index: number): string {
    return $localize`Foto ${index + 1}:number: entfernen`;
  }

  async addPhotos(event: Event): Promise<void> {
    const input = event.target as HTMLInputElement;
    const files = Array.from(input.files ?? []).slice(0, this.maxImages - this.photos.length);
    input.value = '';
    if (files.length === 0) return;
    this.addingPhotos = true;
    try {
      const scaled = await Promise.all(files.map(file => scaleImageToJpeg(file)));
      this.photos = [...this.photos, ...scaled].slice(0, this.maxImages);
    } finally {
      this.addingPhotos = false;
    }
  }

  removePhoto(index: number): void {
    this.photos = this.photos.filter((_, i) => i !== index);
  }

  submit(): void {
    if (this.problem === null) {
      this.showChoiceError = true;
      return;
    }
    if (!this.problem) {
      this.submitted.emit({ condition: 'OK' });
      return;
    }
    const description = this.description.trim();
    this.showDescriptionError = description === '';
    if (this.showDescriptionError) return;
    this.submitted.emit({ condition: 'ISSUE', description, images: this.photos });
  }

  /** Clears the form for the next opening. */
  reset(): void {
    this.problem = null;
    this.description = '';
    this.photos = [];
    this.showChoiceError = false;
    this.showDescriptionError = false;
  }

  close(): void {
    this.visibleChange.emit(false);
  }
}
