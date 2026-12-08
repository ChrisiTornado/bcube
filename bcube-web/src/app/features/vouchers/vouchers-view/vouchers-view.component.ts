import { formatEuro } from '@shared/util/money.util';
import { ChangeDetectionStrategy, Component, OnInit } from '@angular/core';
import { DatePipe } from '@angular/common';
import { HttpErrorResponse } from '@angular/common/http';
import { AbstractControl, FormBuilder, FormGroup, ReactiveFormsModule, ValidationErrors, Validators } from '@angular/forms';
import { ButtonModule } from 'primeng/button';
import { DialogModule } from 'primeng/dialog';
import { InputTextModule } from 'primeng/inputtext';
import { TableModule } from 'primeng/table';
import { ConfirmationService, MessageService } from 'primeng/api';
import { finalize } from 'rxjs';
import { VoucherService } from '@features/vouchers/voucher.service';
import { DiscountType, VoucherResponse } from '@models/responses/payment/voucher-response';
import { CreateVoucherRequest } from '@models/requests/payment/create-voucher-request';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { PagerComponent } from '@shared/ui/pager/pager.component';
import { extractErrorMessage } from '@shared/util/error-message.util';

/** A code is one word (it is stored in capitals). */
function voucherCode(control: AbstractControl): ValidationErrors | null {
  const value = String(control.value ?? '').trim();
  return value === '' || /\s/.test(value) ? { voucherCode: true } : null;
}

/** Optional positive whole number. */
function optionalCount(control: AbstractControl): ValidationErrors | null {
  const value = String(control.value ?? '').trim();
  if (value === '') return null;
  const count = Number(value);
  return Number.isInteger(count) && count >= 1 ? null : { count: true };
}

/** Parses "12,5" as well as "12.5". */
function parseDecimal(value: unknown): number {
  return Number(String(value ?? '').trim().replace(',', '.'));
}

/**
 * Admin vouchers (same as the app's Einstellungen > Gutscheine): newest first, a new voucher with
 * one discount (percent, amount or free hours), limits, an optional expiry day and the card check,
 * and deactivation. There is no editing.
 */
@Component({
  selector: 'app-vouchers-view',
  imports: [ButtonModule, DialogModule, InputTextModule, TableModule, ReactiveFormsModule, DatePipe,
    LoadingSpinnerComponent, PagerComponent],
  templateUrl: './vouchers-view.component.html',
  changeDetection: ChangeDetectionStrategy.Eager,
  styleUrl: './vouchers-view.component.css'
})
export class VouchersViewComponent implements OnInit {
  readonly types: { value: DiscountType; label: string }[] = [
    { value: 'PERCENTAGE', label: $localize`Prozent` },
    { value: 'FIXED_AMOUNT', label: $localize`Betrag` },
    { value: 'FREE_HOURS', label: $localize`Freistunden` }
  ];

  vouchers: VoucherResponse[] = [];
  page = 0;
  totalPages = 0;
  loading = false;
  loadError = false;

  dialogVisible = false;
  submitted = false;
  saving = false;
  form!: FormGroup;

  constructor(
    private voucherService: VoucherService,
    private fb: FormBuilder,
    private messageService: MessageService,
    private confirmationService: ConfirmationService
  ) { }

  ngOnInit(): void {
    this.form = this.newForm();
    this.loadPage(0);
  }

  loadPage(page: number): void {
    this.loading = true;
    this.loadError = false;
    this.voucherService.getPage(page)
      .pipe(finalize(() => this.loading = false))
      .subscribe({
        next: result => {
          this.vouchers = result.content;
          this.page = result.number;
          this.totalPages = result.totalPages;
        },
        error: (err: HttpErrorResponse) => {
          this.loadError = true;
          this.showError(err, $localize`Gutscheine konnten nicht geladen werden.`);
        }
      });
  }

  discountLabel(voucher: VoucherResponse): string {
    switch (voucher.discountType) {
      case 'FIXED_AMOUNT':
        return formatEuro((voucher.discountAmountCents ?? 0));
      case 'FREE_HOURS':
        return $localize`${String(voucher.discountHours ?? 0).replace('.', ',')}:value: Std. gratis`;
      default:
        return `${voucher.discountPercentage ?? 0} %`;
    }
  }

  limitsLabel(voucher: VoucherResponse): string {
    const total = voucher.maxRedemptionsTotal == null ? '' : $localize`, insgesamt ${voucher.maxRedemptionsTotal}:maxRedemptionsTotal:×`;
    return $localize`${voucher.maxRedemptionsPerUser}:maxRedemptionsPerUser:× pro Person${total}:total:`;
  }

  isExpired(voucher: VoucherResponse): boolean {
    return voucher.expiresAt != null && new Date(voucher.expiresAt).getTime() < Date.now();
  }

  get valueLabel(): string {
    switch (this.form.value.discountType as DiscountType) {
      case 'FIXED_AMOUNT': return $localize`Betrag in €`;
      case 'FREE_HOURS': return $localize`Stunden`;
      default: return $localize`Rabatt in %`;
    }
  }

  /** Today in the browser, as yyyy-MM-dd for the date input's minimum. */
  get today(): string {
    const now = new Date();
    return `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`;
  }

  openDialog(): void {
    this.form = this.newForm();
    this.submitted = false;
    this.dialogVisible = true;
  }

  setType(type: DiscountType): void {
    this.form.patchValue({ discountType: type });
    this.form.controls['value'].updateValueAndValidity();
  }

  create(): void {
    this.submitted = true;
    if (this.form.invalid) return;
    this.saving = true;
    this.voucherService.create(this.toRequest())
      .pipe(finalize(() => this.saving = false))
      .subscribe({
        next: res => {
          this.dialogVisible = false;
          this.messageService.add({ key: 'main', severity: 'success', summary: $localize`Erfolg`, detail: res.message || $localize`Gutschein angelegt.` });
          this.loadPage(0);
        },
        error: (err: HttpErrorResponse) => this.showError(err, $localize`Gutschein konnte nicht angelegt werden.`)
      });
  }

  confirmDeactivate(voucher: VoucherResponse): void {
    this.confirmationService.confirm({
      header: $localize`Gutschein deaktivieren?`,
      message: $localize`${voucher.code}:code: kann danach nicht mehr eingelöst werden. Das lässt sich nicht rückgängig machen.`,
      icon: 'pi pi-exclamation-triangle',
      acceptLabel: $localize`Deaktivieren`,
      rejectLabel: $localize`Abbrechen`,
      accept: () => this.voucherService.deactivate(voucher.id).subscribe({
        next: res => {
          this.vouchers = this.vouchers.map(v => v.id === voucher.id ? res.data : v);
          this.messageService.add({ key: 'main', severity: 'success', summary: $localize`Erfolg`, detail: $localize`Gutschein deaktiviert.` });
        },
        error: (err: HttpErrorResponse) => this.showError(err, $localize`Gutschein konnte nicht deaktiviert werden.`)
      })
    });
  }

  /** The request the form describes. */
  toRequest(): CreateVoucherRequest {
    const value = this.form.value;
    const amount = parseDecimal(value.value);
    const total = String(value.maxRedemptionsTotal ?? '').trim();
    const request: CreateVoucherRequest = {
      code: String(value.code).trim().toUpperCase(),
      name: String(value.name).trim(),
      discountType: value.discountType,
      maxRedemptionsPerUser: Number(value.maxRedemptionsPerUser),
      requiresCardVerification: !!value.requiresCardVerification
    };
    if (value.discountType === 'FIXED_AMOUNT') request.discountAmountCents = Math.round(amount * 100);
    else if (value.discountType === 'FREE_HOURS') request.discountHours = amount;
    else request.discountPercentage = amount;
    if (total !== '') request.maxRedemptionsTotal = Number(total);
    // Valid through the whole chosen day (local time, i.e. Vienna for the admins).
    if (value.expiresOn) request.expiresAt = new Date(`${value.expiresOn}T23:59:00`).toISOString();
    return request;
  }

  private newForm(): FormGroup {
    const form = this.fb.group({
      code: ['', voucherCode],
      name: ['', [Validators.required, (c: AbstractControl) => String(c.value ?? '').trim() ? null : { required: true }]],
      discountType: ['PERCENTAGE' as DiscountType],
      value: [''],
      maxRedemptionsPerUser: ['1', [Validators.required, Validators.pattern(/^\s*[1-9]\d*\s*$/)]],
      maxRedemptionsTotal: ['', optionalCount],
      expiresOn: [''],
      requiresCardVerification: [false]
    });
    // The value's rule depends on the type: 1-100 whole percent, or a positive amount / hours.
    form.controls.value.setValidators((control: AbstractControl) => {
      const amount = parseDecimal(control.value);
      if (String(control.value ?? '').trim() === '' || !Number.isFinite(amount)) return { value: true };
      if (form.controls.discountType.value === 'PERCENTAGE') {
        return Number.isInteger(amount) && amount >= 1 && amount <= 100 ? null : { value: true };
      }
      return amount > 0 ? null : { value: true };
    });
    return form;
  }

  private showError(err: HttpErrorResponse, fallback: string): void {
    this.messageService.add({ key: 'main', severity: 'error', summary: $localize`Fehler`, detail: extractErrorMessage(err, fallback) });
  }
}
