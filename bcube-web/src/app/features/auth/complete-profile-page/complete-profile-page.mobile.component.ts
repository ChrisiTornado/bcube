import { Component, ChangeDetectionStrategy } from '@angular/core';
import { CompleteProfileDialogMobileComponent } from '@features/auth/complete-profile-dialog/complete-profile-dialog.mobile.component';
import { CompleteProfilePageComponent } from './complete-profile-page.component';

/**
 * The 'complete your profile' page on a phone: hosts the full-screen sheet. Where it leads afterwards is the desktop page's.
 */
@Component({
  selector: 'app-complete-profile-page-mobile',
  imports: [CompleteProfileDialogMobileComponent],
  changeDetection: ChangeDetectionStrategy.Eager,
  templateUrl: './complete-profile-page.mobile.component.html',
  styleUrl: './complete-profile-page.mobile.component.css'
})
export class CompleteProfilePageMobileComponent extends CompleteProfilePageComponent {}
