import { ChangeDetectionStrategy, Component } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { ButtonModule } from 'primeng/button';
import { InputOtpModule } from 'primeng/inputotp';
import { ToastModule } from 'primeng/toast';
import { AuthContainerMobileComponent } from '@features/auth/auth-container/auth-container.mobile.component';
import { VerifyEmailComponent } from './verify-email.component';

/**
 * The e-mail code on a phone. Confirming and resending are the desktop view's.
 */
@Component({
  selector: 'app-verify-email-mobile',
  imports: [FormsModule, ButtonModule, InputOtpModule, ToastModule, AuthContainerMobileComponent],
  templateUrl: './verify-email.mobile.component.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
  styleUrls: ['./verify-email.component.css', './verify-email.mobile.component.css']
})
export class VerifyEmailMobileComponent extends VerifyEmailComponent {}
