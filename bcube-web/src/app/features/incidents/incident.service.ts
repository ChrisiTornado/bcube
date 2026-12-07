import { Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable, map } from 'rxjs';
import { environment } from '@environments/environment';
import { ApiResponse } from '@models/responses/api-response';
import { PageResponse } from '@models/responses/page-response';
import { IncidentResponse, IncidentStatus } from '@models/responses/incident/incident-response';

/** /api/bookings/incidents (booking-service, ROLE_ADMIN): problems reported at check-in/out. */
@Injectable({ providedIn: 'root' })
export class IncidentService {
  private readonly url = `${environment.bookingApiUrl}/incidents`;

  constructor(private http: HttpClient) { }

  /** Newest first; status null = all. */
  getPage(page: number, status: IncidentStatus | null, size = 20): Observable<PageResponse<IncidentResponse>> {
    const params: Record<string, string | number> = { page, size };
    if (status) params['status'] = status;
    return this.http.get<ApiResponse<PageResponse<IncidentResponse>>>(this.url, { params }).pipe(map(res => res.data));
  }

  get(id: number): Observable<IncidentResponse> {
    return this.http.get<ApiResponse<IncidentResponse>>(`${this.url}/${id}`).pipe(map(res => res.data));
  }

  update(id: number, status: IncidentStatus, adminNote: string | null): Observable<ApiResponse<IncidentResponse>> {
    return this.http.patch<ApiResponse<IncidentResponse>>(`${this.url}/${id}`, { status, adminNote });
  }

  /** Open and in-progress ones (the count in the menu). */
  unresolvedCount(): Observable<number> {
    return this.http.get<ApiResponse<number>>(`${this.url}/unresolved-count`).pipe(map(res => res.data));
  }
}
