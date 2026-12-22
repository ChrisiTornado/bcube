import { ChangeDetectionStrategy, Component } from '@angular/core';
import { DatePipe } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { ButtonModule } from 'primeng/button';
import { BackButtonComponent } from '@shared/ui/back-button/back-button.component';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { IncidentDetailsComponent } from './incident-details.component';

/**
 * One reported problem on a phone: the cards stacked, status and note at the bottom. Loading and saving are the desktop view's; the template is shared.
 */
@Component({
  selector: 'app-incident-details-mobile',
  imports: [ButtonModule, DatePipe, FormsModule, RouterLink, BackButtonComponent, LoadingSpinnerComponent],
  templateUrl: './incident-details.component.html',
  changeDetection: ChangeDetectionStrategy.Eager,
  styleUrls: ['./incident-details.component.css', './incident-details.mobile.component.css']
})
export class IncidentDetailsMobileComponent extends IncidentDetailsComponent {}
