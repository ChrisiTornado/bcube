import { ChangeDetectionStrategy, Component } from '@angular/core';
import { DatePipe } from '@angular/common';
import { ReactiveFormsModule } from '@angular/forms';
import { ButtonModule } from 'primeng/button';
import { DialogModule } from 'primeng/dialog';
import { DatePickerModule } from 'primeng/datepicker';
import { InputTextModule } from 'primeng/inputtext';
import { TableModule } from 'primeng/table';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { PagerComponent } from '@shared/ui/pager/pager.component';
import { VouchersViewComponent } from './vouchers-view.component';

/**
 * The voucher list on a phone: a card per voucher, the create form as a full-screen sheet. Loading, creating and deactivating are the desktop view's.
 */
@Component({
  selector: 'app-vouchers-view-mobile',
  imports: [ButtonModule, DialogModule, DatePickerModule, InputTextModule, TableModule, ReactiveFormsModule, DatePipe,
    LoadingSpinnerComponent, PagerComponent],
  templateUrl: './vouchers-view.mobile.component.html',
  changeDetection: ChangeDetectionStrategy.Eager,
  styleUrls: ['./vouchers-view.component.css', './vouchers-view.mobile.component.css']
})
export class VouchersViewMobileComponent extends VouchersViewComponent {}
