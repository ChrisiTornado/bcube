import { Component, ChangeDetectionStrategy } from '@angular/core';
import { ReactiveFormsModule } from '@angular/forms';
import { ButtonModule } from 'primeng/button';
import { ToastModule } from 'primeng/toast';
import { RippleModule } from 'primeng/ripple';
import { AuthContainerMobileComponent } from '@features/auth/auth-container/auth-container.mobile.component';
import { InputTextModule } from 'primeng/inputtext';
import { ConfirmDialogModule } from 'primeng/confirmdialog';
import { EmailResetComponent } from './email-reset.component';

/**
 * Requesting a password reset on a phone. The request is the desktop view's.
 */
@Component({
    selector: 'app-email-reset-mobile',
    imports: [
    ReactiveFormsModule,
    ButtonModule,
    ToastModule,
    RippleModule,
    AuthContainerMobileComponent,
    InputTextModule,
    ConfirmDialogModule
],
    templateUrl: './email-reset.mobile.component.html',
    changeDetection: ChangeDetectionStrategy.Eager,
  styleUrls: ['./email-reset.component.css', './email-reset.mobile.component.css']
})
export class EmailResetMobileComponent extends EmailResetComponent {}
