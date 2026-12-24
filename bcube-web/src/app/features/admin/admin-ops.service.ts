import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable, map } from 'rxjs';
import { environment } from '@environments/environment';
import { ApiResponse } from '@models/responses/api-response';
import { PageResponse } from '@models/responses/page-response';
import { PATTERNS } from '@shared/util/validation-patterns';

/** A lock as access-service sees it (Nuki's state plus our codes), with the cubes that use it. */
export interface LockStatus {
  smartlockId: number;
  /** The name in the Nuki app; null when Nuki doesn't know the lock (or in mock mode). */
  name: string | null;
  /** False: Nuki doesn't know this id - a typo in a cube, or a lock of another account. */
  known: boolean;
  state: string | null;
  online: boolean | null;
  batteryCritical: boolean | null;
  batteryCharge: number | null;
  doorOpen: boolean | null;
  activeCodes: number;
  pendingRemovals: number;
  failedRemovals: number;
  cubes: { id: number; name: string; active: boolean }[];
  /** One of our locks that is on no cube: it can be assigned again or deleted. */
  spare?: boolean;
}

export interface LockOverview {
  /** Nuki is switched off (nuki.mock-enabled): no lock is called. */
  mock: boolean;
  nukiReachable: boolean;
  locks: LockStatus[];
  /** Cubes without a lock: the choices when adding one. */
  freeCubes: { id: number; name: string; active: boolean }[];
}

export interface AuditEntry {
  id: number;
  createdAt: string;
  actorId: number | null;
  actorName: string | null;
  action: string;
  targetType: string;
  targetId: string | null;
  summary: string;
}

/** user-service's audit log, next to the other API paths (same origin + /api prefix as authUrl). */
const AUDIT_URL = environment.authUrl.replace(PATTERNS.trailingAuthPath, '') + '/admin/audit';

/** The admin's operations pages: locks and the audit log. */
@Injectable({ providedIn: 'root' })
export class AdminOpsService {
  private readonly http = inject(HttpClient);

  getLocks(): Observable<LockOverview> {
    return this.http.get<ApiResponse<LockOverview>>(environment.adminStudioApiUrl + '/locks').pipe(map(res => res.data));
  }

  /** Opens the lock's door now (someone is outside and the code does not work); logged with the reason. */
  openLock(smartlockId: number, reason: string): Observable<{ mock: boolean; message: string }> {
    return this.http.post<ApiResponse<{ mock: boolean }>>(environment.adminStudioApiUrl + '/locks/' + smartlockId + '/open', { reason })
      .pipe(map(res => ({ mock: res.data.mock, message: res.message })));
  }

  /** Adds a lock to a cube without one; the server asks Nuki whether the id exists. */
  addLock(smartlockId: number, studioId: number): Observable<string> {
    return this.http.post<ApiResponse<void>>(environment.adminStudioApiUrl + '/locks', { smartlockId, studioId })
      .pipe(map(res => res.message));
  }

  /** Changes a lock's id or cube; no cube makes it a spare. */
  updateLock(oldId: number, smartlockId: number, studioId: number | null): Observable<string> {
    return this.http.put<ApiResponse<void>>(environment.adminStudioApiUrl + '/locks/' + oldId, { smartlockId, studioId })
      .pipe(map(res => res.message));
  }

  /** Takes the lock off its cube; it stays as a spare. */
  unassignLock(smartlockId: number): Observable<string> {
    return this.http.post<ApiResponse<void>>(environment.adminStudioApiUrl + '/locks/' + smartlockId + '/unassign', {})
      .pipe(map(res => res.message));
  }

  /** Only for a lock that is on no cube. */
  deleteLock(smartlockId: number): Observable<string> {
    return this.http.delete<ApiResponse<void>>(environment.adminStudioApiUrl + '/locks/' + smartlockId)
      .pipe(map(res => res.message));
  }

  getAudit(page: number, size = 20): Observable<PageResponse<AuditEntry>> {
    return this.http.get<ApiResponse<PageResponse<AuditEntry>>>(AUDIT_URL, { params: { page, size } })
      .pipe(map(res => res.data));
  }
}
