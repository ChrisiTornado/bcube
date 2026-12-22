import { Component, ChangeDetectionStrategy } from '@angular/core';
import { ReactiveFormsModule } from '@angular/forms';
import { MessageService } from 'primeng/api';
import { ToastModule } from 'primeng/toast';
import { ConfirmDialogModule } from 'primeng/confirmdialog';
import { InputTextModule } from 'primeng/inputtext';
import { ButtonModule } from 'primeng/button';
import { AuthContainerMobileComponent } from '@features/auth/auth-container/auth-container.mobile.component';
import { ChangePasswordComponent } from './change-password.component';

/**
 * Choosing a new password on a phone. Reset steps and validation are the desktop view's.
 */
@Component({
    selector: 'app-change-password-mobile',
    imports: [
    ReactiveFormsModule,
    ToastModule,
    ConfirmDialogModule,
    InputTextModule,
    ButtonModule,
    AuthContainerMobileComponent
],
    templateUrl: './change-password.mobile.component.html',
    changeDetection: ChangeDetectionStrategy.Eager,
    providers: [MessageService],
  styleUrls: ['./change-password.component.css', './change-password.mobile.component.css']
})
export class ChangePasswordMobileComponent extends ChangePasswordComponent {}
