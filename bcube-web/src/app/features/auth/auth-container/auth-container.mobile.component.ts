import { ChangeDetectionStrategy, Component, Input } from '@angular/core';
import { ToastModule } from 'primeng/toast';

/**
 * Frame of the sign-in, registration and code pages on a phone: no card around the form, the
 * page itself is the surface, with room for the notch and the home bar. The pages project their
 * form into it like into the desktop container.
 */
@Component({
  selector: 'app-auth-container-mobile',
  imports: [ToastModule],
  templateUrl: './auth-container.mobile.component.html',
  styleUrl: './auth-container.mobile.component.css',
  changeDetection: ChangeDetectionStrategy.Eager
})
export class AuthContainerMobileComponent {
  @Input() title = '';
}
