import { ChangeDetectionStrategy, Component } from '@angular/core';
import { ReactiveFormsModule } from '@angular/forms';
import { ButtonModule } from 'primeng/button';
import { InputTextModule } from 'primeng/inputtext';
import { BackButtonComponent } from '@shared/ui/back-button/back-button.component';
import { ProfileEditComponent } from './profile-edit.component';

/**
 * Personal data / address on a phone: one field per row, full-width buttons. The form is a
 * single column on the desktop as well, so the markup is shared; the phone stylesheet sizes the
 * fields for fingers and pins save / cancel to the bottom edge.
 */
@Component({
  selector: 'app-profile-edit-mobile',
  imports: [ReactiveFormsModule, ButtonModule, InputTextModule, BackButtonComponent],
  templateUrl: './profile-edit.component.html',
  styleUrls: ['./profile-edit.component.css', './profile-edit.mobile.component.css'],
  changeDetection: ChangeDetectionStrategy.Eager
})
export class ProfileEditMobileComponent extends ProfileEditComponent {}
