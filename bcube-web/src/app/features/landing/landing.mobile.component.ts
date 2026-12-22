import { ChangeDetectionStrategy, Component } from '@angular/core';
import { RouterLink } from '@angular/router';
import { LandingComponent } from './landing.component';

/**
 * The info page on a phone: the desktop content in one column, cards as swipeable rows. Content and links are shared with the desktop page (same template); only the layout differs.
 */
@Component({
  selector: 'app-landing-mobile',
  imports: [RouterLink],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './landing.component.html',
  styleUrls: ['./landing.component.css', './landing.mobile.component.css']
})
export class LandingMobileComponent extends LandingComponent {}
