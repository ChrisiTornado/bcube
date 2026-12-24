import { Component, ChangeDetectionStrategy } from '@angular/core';
import { ReactiveFormsModule } from '@angular/forms';
import { DialogModule } from 'primeng/dialog';
import { RouterLink } from '@angular/router';
import { ButtonModule } from 'primeng/button';
import { InputTextModule } from 'primeng/inputtext';
import { RippleModule } from 'primeng/ripple';
import { CompleteProfileDialogComponent } from './complete-profile-dialog.component';

/**
 * The 'complete your profile / accept the terms' step on a phone: a full-screen sheet instead of a centred dialog. Fields, validation and saving are the desktop dialog's.
 */
@Component({
  selector: 'app-complete-profile-dialog-mobile',
  imports: [DialogModule, ReactiveFormsModule, ButtonModule, InputTextModule, RippleModule, RouterLink],
  templateUrl: './complete-profile-dialog.component.html',
  changeDetection: ChangeDetectionStrategy.Eager,
  styleUrls: ['./complete-profile-dialog.component.css', './complete-profile-dialog.mobile.component.css']
})
export class CompleteProfileDialogMobileComponent extends CompleteProfileDialogComponent {
  override readonly dialogStyle = { width: '92vw', maxHeight: '90dvh' };
}
