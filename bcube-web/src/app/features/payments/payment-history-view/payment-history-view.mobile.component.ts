import { Component, ChangeDetectionStrategy } from '@angular/core';
import { CommonModule } from '@angular/common';
import { TableModule } from 'primeng/table';
import { ButtonModule } from 'primeng/button';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { PagerComponent } from '@shared/ui/pager/pager.component';
import { BackButtonComponent } from '@shared/ui/back-button/back-button.component';
import { PaymentHistoryViewComponent } from './payment-history-view.component';

/**
 * A customer's payments on a phone: a card per payment with the invoice downloads. Loading, paging and downloads are the desktop view's.
 */
@Component({
    selector: 'app-payment-history-view-mobile',
    imports: [BackButtonComponent, PagerComponent, CommonModule, TableModule, ButtonModule, LoadingSpinnerComponent],
    templateUrl: './payment-history-view.mobile.component.html',
    changeDetection: ChangeDetectionStrategy.Eager,
  styleUrls: ['./payment-history-view.component.css', './payment-history-view.mobile.component.css']
})
export class PaymentHistoryViewMobileComponent extends PaymentHistoryViewComponent {}
