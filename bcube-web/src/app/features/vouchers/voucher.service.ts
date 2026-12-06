import { Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable, map } from 'rxjs';
import { environment } from '@environments/environment';
import { ApiResponse } from '@models/responses/api-response';
import { PageResponse } from '@models/responses/page-response';
import { VoucherResponse } from '@models/responses/payment/voucher-response';
import { CreateVoucherRequest } from '@models/requests/payment/create-voucher-request';

/** /api/admin/payments/vouchers (payment-service, ROLE_ADMIN). Vouchers are created and later
 *  deactivated; there is no editing (same as the app). */
@Injectable({ providedIn: 'root' })
export class VoucherService {
  private readonly url = `${environment.adminPaymentApiUrl}/vouchers`;

  constructor(private http: HttpClient) { }

  /** Newest first. */
  getPage(page: number, size = 20): Observable<PageResponse<VoucherResponse>> {
    return this.http
      .get<ApiResponse<PageResponse<VoucherResponse>>>(this.url, { params: { page, size } })
      .pipe(map(res => res.data));
  }

  create(request: CreateVoucherRequest): Observable<ApiResponse<VoucherResponse>> {
    return this.http.post<ApiResponse<VoucherResponse>>(this.url, request);
  }

  deactivate(id: number): Observable<ApiResponse<VoucherResponse>> {
    return this.http.patch<ApiResponse<VoucherResponse>>(`${this.url}/${id}/deactivate`, {});
  }
}
