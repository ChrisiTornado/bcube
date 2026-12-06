import { StudioPinPickerComponent } from '@features/studios/shared/studio-pin-picker/studio-pin-picker.component';
import { Component, EventEmitter, Input, Output, ChangeDetectionStrategy, inject } from '@angular/core';
import { FormControl, FormGroup, ReactiveFormsModule } from '@angular/forms';
import { InputTextModule } from 'primeng/inputtext';
import { TextareaModule } from 'primeng/textarea';
import { InputNumberModule } from 'primeng/inputnumber';
import { PickedImage } from '@shared/util/image-file.util';
import { StudioImagePickerComponent } from '@features/studios/studio-image-picker/studio-image-picker.component';
import { RulesService } from '@core/services/rules.service';

@Component({
  selector: 'app-studio-form-fields',
  imports: [StudioPinPickerComponent, ReactiveFormsModule, InputTextModule, TextareaModule, InputNumberModule, StudioImagePickerComponent],
  templateUrl: './studio-form-fields.component.html',
  changeDetection: ChangeDetectionStrategy.Eager,
  styleUrl: './studio-form-fields.component.css'
})
export class StudioFormFieldsComponent {
  /** From studio-service's rules (GET /api/studios/rules); null when they could not be loaded. */
  readonly requiredImageCount: number | null = inject(RulesService).studio?.imageCount ?? null;

  @Input() form!: FormGroup;
  @Input() submitted = false;
  @Input() pickedImages: PickedImage[] = [];
  @Input() showImageError = false;
  /** Editing an existing cube: shows the "Buchbar" switch. */
  @Input() editing = false;
  @Output() imagesChange = new EventEmitter<PickedImage[]>();

  get name() { return this.form.get('name') as FormControl; }
  get description() { return this.form.get('description') as FormControl; }
  get city() { return this.form.get('city') as FormControl; }
  get country() { return this.form.get('country') as FormControl; }
  get plz() { return this.form.get('plz') as FormControl; }
  get street() { return this.form.get('street') as FormControl; }
  get smartlockId() { return this.form.get('smartlockId') as FormControl; }
  get hourlyRate() { return this.form.get('hourlyRate') as FormControl; }
  get images() { return this.form.get('images')!; }
  get isActive() { return this.form.get('isActive') as FormControl; }
}
