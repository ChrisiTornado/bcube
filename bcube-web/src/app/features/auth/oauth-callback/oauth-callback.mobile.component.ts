import { Component, ChangeDetectionStrategy } from '@angular/core';
import { ToastModule } from 'primeng/toast';
import { AuthContainerMobileComponent } from '@features/auth/auth-container/auth-container.mobile.component';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { OauthCallbackComponent } from './oauth-callback.component';

/**
 * The Google sign-in landing page on a phone: the same hand-off in the phone frame. The token handling is the desktop page's.
 */
@Component({
  selector: 'app-oauth-callback-mobile',
  imports: [ToastModule, AuthContainerMobileComponent, LoadingSpinnerComponent],
  templateUrl: './oauth-callback.mobile.component.html',
  changeDetection: ChangeDetectionStrategy.Eager,
  styleUrls: ['./oauth-callback.component.css', './oauth-callback.mobile.component.css']
})
export class OauthCallbackMobileComponent extends OauthCallbackComponent {}
