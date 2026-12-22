import { Component, ChangeDetectionStrategy } from '@angular/core';
import { AuthContainerMobileComponent } from '@features/auth/auth-container/auth-container.mobile.component';
import { ReactiveFormsModule } from '@angular/forms';
import { ConfirmDialogModule } from 'primeng/confirmdialog';
import { ToastModule } from 'primeng/toast';
import { ButtonModule } from 'primeng/button';
import { EnterCodeComponent } from './enter-code.component';

/**
 * Entering the reset code on a phone. The code check is the desktop view's.
 */
@Component({
    selector: 'app-enter-code-mobile',
    imports: [
    ReactiveFormsModule,
    AuthContainerMobileComponent,
    ToastModule,
    ButtonModule,
    ConfirmDialogModule
],
    templateUrl: './enter-code.mobile.component.html',
    changeDetection: ChangeDetectionStrategy.Eager,
  styleUrls: ['./enter-code.component.css', './enter-code.mobile.component.css']
})
export class EnterCodeMobileComponent extends EnterCodeComponent {}
