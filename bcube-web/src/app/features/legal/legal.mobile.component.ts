import { Component, ChangeDetectionStrategy } from '@angular/core';
import { RouterModule } from '@angular/router';
import { LegalComponent } from './legal.component';

/**
 * Imprint, privacy and terms on a phone: tabs as a scrolling row, text at reading width. Tab handling and the way back are the desktop page's; the template is shared.
 */
@Component({
    selector: 'app-legal-mobile',
    imports: [RouterModule],
    templateUrl: './legal.component.html',
    changeDetection: ChangeDetectionStrategy.Eager,
  styleUrls: ['./legal.component.css', './legal.mobile.component.css']
})
export class LegalMobileComponent extends LegalComponent {}
