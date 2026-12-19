import {Component, Input, OnInit, ChangeDetectionStrategy} from '@angular/core';
import {finalize} from "rxjs";
import { HttpErrorResponse } from '@angular/common/http';
import { Studio } from '@models/studio.model';
import { StudioService } from '@features/studios/studio.service';
import { MessageService } from 'primeng/api';
import { FormBuilder, FormGroup, ReactiveFormsModule } from "@angular/forms";
import { UpdateStudioRequest } from '@models/requests/studio/update-studio-request';
import { ApiResponse } from '@models/responses/api-response';
import { StudioResponse } from '@models/responses/studio/studio-response';
import { TableModule } from 'primeng/table';
import { ButtonModule } from 'primeng/button';
import { DialogModule } from 'primeng/dialog';

import { ToastModule } from 'primeng/toast';
import { extractErrorMessage } from '@shared/util/error-message.util';
import { PickedImage, pickedImagesToByteArrays } from '@shared/util/image-file.util';
import { buildStudioForm, patchStudioDetails, studioDetailFields, studioPositionFields } from '@features/studios/shared/studio-form.util';
import { StudioFormFieldsComponent } from '@features/studios/shared/studio-form-fields/studio-form-fields.component';

import { RulesService } from '@core/services/rules.service';
@Component({
    selector: 'app-update-studio',
    imports: [ToastModule, DialogModule, TableModule, ButtonModule, ReactiveFormsModule, StudioFormFieldsComponent],
    templateUrl: './update-studio.component.html',
    changeDetection: ChangeDetectionStrategy.Eager,
    styleUrl: './update-studio.component.css'
})
export class UpdateStudioComponent implements OnInit {
  @Input() studio!: Studio;
  @Input() detailMode = false;
  loading!: boolean;

  createForm!: FormGroup;
  visible!: boolean;
  submitted!: boolean;
  pickedImages: PickedImage[] = [];
  /** The cube with its details (equipment, access); null until loaded. */
  details: Studio | null = null;
  detailsLoading = false;

  constructor(private studioService: StudioService, private messageService: MessageService, private fb: FormBuilder,
              private rulesService: RulesService) {}

ngOnInit(): void {
  this.createForm = buildStudioForm(this.fb, this.rulesService.studio?.imageCount ?? Number.NaN, this.studio, this.rulesService.studio);
  this.details = this.studio.equipment !== undefined ? this.studio : null;
  this.pickedImages = this.getExistingGallery().map(preview => ({ preview }));
}

openDialog() {
    this.visible = true;
    // From a list the cube comes without its details: load them first, so saving can't wipe them.
    if (!this.details) {
      this.detailsLoading = true;
      this.studioService.getStudioById(this.studio.id)
        .pipe(finalize(() => this.detailsLoading = false))
        .subscribe({
          next: studio => {
            this.details = studio;
            patchStudioDetails(this.fb, this.createForm, studio);
          },
          error: () => this.messageService.add({ key: 'main', severity: 'error', summary: $localize`Fehler`,
            detail: $localize`Die Ausstattung konnte nicht geladen werden. Sie bleibt beim Speichern unverändert.` })
        });
    }
  }

  closeDialog() {
  this.visible = false;
  this.pickedImages = this.getExistingGallery().map(preview => ({ preview }));

  this.createForm.patchValue({
    smartlockId: this.studio.smartlockId,
    name: this.studio.name,
    description: this.studio.description,
    city: this.studio.city,
    country: this.studio.country,
    plz: this.studio.plz,
    street: this.studio.street,
    hourlyRate: this.studio.hourlyRateCents / 100,
    images: this.getExistingGallery(),
    latitude: this.studio.latitude ?? null,
    longitude: this.studio.longitude ?? null,
    pinMoved: false,
    isActive: this.studio.isActive
  });
  if (this.details) {
    patchStudioDetails(this.fb, this.createForm, this.details);
  }
}

  onImagesChanged(images: PickedImage[]): void {
    this.pickedImages = images;
    this.createForm.patchValue({ images: images.map(image => image.preview) });
  }

submit() {
  this.submitted = true;
  if (this.createForm.invalid) return;
  this.loading = true;

  void pickedImagesToByteArrays(this.pickedImages).then(galleryBytes => {
    const payload: UpdateStudioRequest = {
      id: this.studio.id,
      smartlockId: this.smartlockId.value,
      name: this.name.value,
      description: this.description.value,
      city: this.city.value,
      country: this.country.value,
      plz: this.plz.value,
      street: this.street.value,
      image: galleryBytes[0] ?? [],
      images: galleryBytes,
      hourlyRateCents: Math.round(this.hourlyRate.value * 100),
      ...studioPositionFields(this.createForm, true),
      // Only once loaded: without them studio-service keeps the stored details.
      ...(this.details ? studioDetailFields(this.createForm) : {})
    };

    this.studioService.update(payload)
      .pipe(finalize(() => this.loading = false))
      .subscribe({
        next: (res: ApiResponse<StudioResponse>) => {
          if (res.data) this.details = res.data as unknown as Studio;
          this.studioService.reloadAllStudios();
          this.messageService.add({ key: 'main', severity: 'success', summary: $localize`Erfolgreich`, detail: res.message });
          this.closeDialog();
        },
        error: (e: HttpErrorResponse) => {
          const message = extractErrorMessage(e, $localize`Ein unbekannter Fehler ist aufgetreten.`);
          this.messageService.add({ key: 'main', severity: 'error', summary: $localize`Fehler`, detail: message });
        }
      });
  });
}

  getImageSrc(): string {
  const value = this.studio.imageBase64;

  if (!value || typeof value !== 'string') {
    return '';
  }

  return value.startsWith('data:image') ? value : 'data:image/png;base64,' + value;
}

  getExistingGallery(): string[] {
    const gallery = this.studio.imageGalleryBase64?.filter(Boolean) ?? [];
    return gallery.length > 0 ? gallery : (this.studio.imageBase64 ? [this.getImageSrc()] : []);
  }

  get name() { return this.createForm.get('name')!; }
  get description() { return this.createForm.get('description')!; }
  get city() { return this.createForm.get('city')!; }
  get country() { return this.createForm.get('country')!; }
  get plz() { return this.createForm.get('plz')!; }
  get street() { return this.createForm.get('street')!; }
  get hourlyRate() { return this.createForm.get('hourlyRate')!; }
  get images() { return this.createForm.get('images')!; }
  get smartlockId() { return this.createForm.get('smartlockId')!; }
}
