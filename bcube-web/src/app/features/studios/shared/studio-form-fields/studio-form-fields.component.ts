import { ButtonModule } from 'primeng/button';
import { StudioPinPickerComponent } from '@features/studios/shared/studio-pin-picker/studio-pin-picker.component';
import { Component, EventEmitter, Input, Output, ChangeDetectionStrategy, inject } from '@angular/core';
import { FormArray, FormBuilder, FormControl, FormGroup, ReactiveFormsModule } from '@angular/forms';
import { equipmentRow } from '@features/studios/shared/studio-form.util';
import { InputTextModule } from 'primeng/inputtext';
import { TextareaModule } from 'primeng/textarea';
import { SelectModule } from 'primeng/select';
import { InputNumberModule } from 'primeng/inputnumber';
import { PickedImage } from '@shared/util/image-file.util';
import { StudioImagePickerComponent } from '@features/studios/studio-image-picker/studio-image-picker.component';
import { RulesService } from '@core/services/rules.service';
import { formatErrorMessage } from '@shared/util/validators.util';

@Component({
  selector: 'app-studio-form-fields',
  imports: [ButtonModule, StudioPinPickerComponent, ReactiveFormsModule, InputTextModule, TextareaModule, InputNumberModule, SelectModule, StudioImagePickerComponent],
  templateUrl: './studio-form-fields.component.html',
  changeDetection: ChangeDetectionStrategy.Eager,
  styleUrl: './studio-form-fields.component.css'
})
export class StudioFormFieldsComponent {
  /** From studio-service's rules (GET /api/studios/rules); null when they could not be loaded. */
  readonly requiredImageCount: number | null = inject(RulesService).studio?.imageCount ?? null;
  readonly rules = inject(RulesService).studio;
  private readonly fb = inject(FormBuilder);

  @Input() form!: FormGroup;
  @Input() submitted = false;
  @Input() pickedImages: PickedImage[] = [];
  @Input() showImageError = false;
  /** Editing an existing cube: shows the "Buchbar" switch. */
  @Input() editing = false;
  @Output() imagesChange = new EventEmitter<PickedImage[]>();

  readonly formatError = formatErrorMessage;

  get name() { return this.form.get('name') as FormControl; }
  get description() { return this.form.get('description') as FormControl; }
  get city() { return this.form.get('city') as FormControl; }
  get country() { return this.form.get('country') as FormControl; }
  get plz() { return this.form.get('plz') as FormControl; }
  get street() { return this.form.get('street') as FormControl; }
  get hourlyRate() { return this.form.get('hourlyRate') as FormControl; }
  get images() { return this.form.get('images')!; }
  get isActive() { return this.form.get('isActive') as FormControl; }
  get capacity() { return this.form.get('capacity') as FormControl; }
  get sizeSqm() { return this.form.get('sizeSqm') as FormControl; }
  get houseRules() { return this.form.get('houseRules') as FormControl; }
  get accessInstructions() { return this.form.get('accessInstructions') as FormControl; }
  get equipment() { return this.form.get('equipment') as FormArray<FormGroup>; }
  get canAddEquipment(): boolean { return this.equipment.length < (this.rules?.maxEquipment ?? 0); }

  addEquipment(): void {
    if (this.canAddEquipment) this.equipment.push(equipmentRow(this.fb, { category: this.lastCategory() ?? '', name: '' }));
  }

  removeEquipment(index: number): void {
    this.equipment.removeAt(index);
  }

  /** Moves a row up (the order is the order customers see within a group). */
  moveEquipmentUp(index: number): void {
    if (index === 0) return;
    const row = this.equipment.at(index);
    this.equipment.removeAt(index);
    this.equipment.insert(index - 1, row);
  }

  /** New rows start in the category of the last one: equipment is usually entered group by group. */
  private lastCategory(): string | null {
    const last = this.equipment.at(this.equipment.length - 1);
    return last?.value.category ?? this.rules?.equipmentCategories[0]?.key ?? null;
  }
}
