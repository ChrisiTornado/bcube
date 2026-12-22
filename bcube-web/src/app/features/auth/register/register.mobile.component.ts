import { Component, ChangeDetectionStrategy } from '@angular/core';
import { RouterModule } from '@angular/router';
import { AuthContainerMobileComponent } from '@features/auth/auth-container/auth-container.mobile.component';
import { ButtonModule } from "primeng/button";
import { ReactiveFormsModule } from '@angular/forms';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { InputTextModule } from 'primeng/inputtext';
import { RegisterComponent } from './register.component';

/**
 * Registration on a phone: the desktop form in the phone frame. Validation and sign-up are the desktop view's.
 */
@Component({
    selector: 'app-register-mobile',
    imports: [InputTextModule, LoadingSpinnerComponent, RouterModule, AuthContainerMobileComponent, ButtonModule, ReactiveFormsModule],
    templateUrl: './register.mobile.component.html',
    changeDetection: ChangeDetectionStrategy.Eager,
  styleUrls: ['./register.component.css', './register.mobile.component.css']
})
export class RegisterMobileComponent extends RegisterComponent {}
