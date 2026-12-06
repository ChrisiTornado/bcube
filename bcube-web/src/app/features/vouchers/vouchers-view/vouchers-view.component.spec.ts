import { ComponentFixture, TestBed } from '@angular/core/testing';
import { registerLocaleData } from '@angular/common';
import localeDeAt from '@angular/common/locales/de-AT';
import { ConfirmationService, MessageService } from 'primeng/api';
import { of } from 'rxjs';
import { VouchersViewComponent } from './vouchers-view.component';
import { VoucherService } from '@features/vouchers/voucher.service';
import { VoucherResponse } from '@models/responses/payment/voucher-response';

registerLocaleData(localeDeAt);

describe('VouchersViewComponent', () => {
  let fixture: ComponentFixture<VouchersViewComponent>;
  let component: VouchersViewComponent;
  let service: jasmine.SpyObj<VoucherService>;

  const voucher: VoucherResponse = {
    id: 1, code: 'SOMMER25', name: 'Sommer', discountType: 'PERCENTAGE', discountPercentage: 25,
    discountAmountCents: null, discountHours: null, maxRedemptionsPerUser: 1, maxRedemptionsTotal: 50,
    expiresAt: null, active: true, requiresCardVerification: false, createdAt: '2026-12-01T10:00:00Z'
  };

  beforeEach(() => {
    service = jasmine.createSpyObj('VoucherService', ['getPage', 'create', 'deactivate']);
    service.getPage.and.returnValue(of({ content: [voucher], totalPages: 1, totalElements: 1, number: 0, size: 20, last: true }));
    service.create.and.returnValue(of({ message: 'Gutschein angelegt', data: voucher }));
    TestBed.configureTestingModule({
      imports: [VouchersViewComponent],
      providers: [{ provide: VoucherService, useValue: service }, MessageService, ConfirmationService]
    });
    fixture = TestBed.createComponent(VouchersViewComponent);
    component = fixture.componentInstance;
    fixture.detectChanges();
  });

  it('lists the vouchers with discount and limits', () => {
    const text = fixture.nativeElement.textContent;
    expect(text).toContain('SOMMER25');
    expect(text).toContain('25 %');
    expect(text).toContain('1× pro Person, insgesamt 50×');
    expect(text).toContain('Aktiv');
  });

  it('builds the request like the app: capitals, one value per type, euros as cents', () => {
    component.openDialog();
    component.form.patchValue({ code: ' winter10 ', name: ' Winter ', value: '12,5', maxRedemptionsPerUser: '2' });
    component.setType('FIXED_AMOUNT');

    expect(component.form.valid).toBeTrue();
    expect(component.toRequest()).toEqual({
      code: 'WINTER10', name: 'Winter', discountType: 'FIXED_AMOUNT', discountAmountCents: 1250,
      maxRedemptionsPerUser: 2, requiresCardVerification: false
    });
  });

  it('a percentage must be a whole number from 1 to 100; a code has no spaces', () => {
    component.openDialog();
    component.form.patchValue({ code: 'A B', name: 'X', value: '12,5' });
    component.form.controls['value'].updateValueAndValidity();
    expect(component.form.controls['value'].invalid).toBeTrue();
    expect(component.form.controls['code'].invalid).toBeTrue();

    component.create();
    expect(service.create).not.toHaveBeenCalled();
  });

  it('creates a valid voucher and reloads the list', () => {
    component.openDialog();
    component.form.patchValue({ code: 'FREI2', name: 'Zwei Stunden', value: '2', expiresOn: '2027-01-31' });
    component.setType('FREE_HOURS');
    component.create();

    const request = service.create.calls.mostRecent().args[0];
    expect(request.discountHours).toBe(2);
    expect(new Date(request.expiresAt!).getDate()).toBe(31);
    expect(service.getPage).toHaveBeenCalledTimes(2);
    expect(component.dialogVisible).toBeFalse();
  });
});
