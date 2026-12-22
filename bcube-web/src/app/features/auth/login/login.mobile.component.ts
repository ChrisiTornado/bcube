import { Component, ChangeDetectionStrategy } from '@angular/core';
import { RouterModule } from '@angular/router';
import { ButtonModule } from "primeng/button";
import { AuthContainerMobileComponent } from '@features/auth/auth-container/auth-container.mobile.component';
import { ReactiveFormsModule } from '@angular/forms';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { ToastModule } from 'primeng/toast';
import { InputTextModule } from 'primeng/inputtext';
import { LoginComponent } from './login.component';

/**
 * Sign-in on a phone: the desktop form in the phone frame (no card, full-width thumb-sized controls). Sign-in, Google and Apple are the desktop view's.
 */
@Component({
    selector: 'app-login-mobile',
    imports: [LoadingSpinnerComponent, RouterModule, ButtonModule, AuthContainerMobileComponent, ReactiveFormsModule, ToastModule, InputTextModule],
    templateUrl: './login.mobile.component.html',
    changeDetection: ChangeDetectionStrategy.Eager,
  styleUrls: ['./login.component.css', './login.mobile.component.css']
})
export class LoginMobileComponent extends LoginComponent {}
