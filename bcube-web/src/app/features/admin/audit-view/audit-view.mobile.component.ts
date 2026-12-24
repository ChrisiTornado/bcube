import { ChangeDetectionStrategy, Component } from '@angular/core';
import { DatePipe, NgTemplateOutlet } from '@angular/common';
import { RouterLink } from '@angular/router';
import { ButtonModule } from 'primeng/button';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { PagerComponent } from '@shared/ui/pager/pager.component';
import { AuditViewComponent } from './audit-view.component';

/**
 * The admin log on a phone: entries as a compact list. Loading and paging are the desktop view's; the template is shared.
 */
@Component({
  selector: 'app-audit-view-mobile',
  imports: [ButtonModule, RouterLink, NgTemplateOutlet, DatePipe, LoadingSpinnerComponent, PagerComponent],
  templateUrl: './audit-view.component.html',
  changeDetection: ChangeDetectionStrategy.Eager,
  styleUrls: ['./audit-view.component.css', './audit-view.mobile.component.css']
})
export class AuditViewMobileComponent extends AuditViewComponent {}
