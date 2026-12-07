import { HttpClient } from '@angular/common/http';
import { Injectable, inject } from '@angular/core';
import { Observable, catchError, forkJoin, map, of, tap } from 'rxjs';
import { environment } from '@environments/environment';
import { ApiResponse } from '@models/responses/api-response';

/** booking-service's booking rules (GET /api/bookings/rules, `bcube.booking.rules.*`). */
export interface BookingRules {
  /** Start and end times lie on this grid (minutes). */
  slotMinutes: number;
  /** Preselected range, `HH:mm`. */
  defaultStart: string;
  defaultEnd: string;
  /** How many months ahead a cube can be booked. */
  bookingHorizonMonths: number;
  /** A storno at least this many hours before the start is refunded in full, a later one with lateRefundPercent. */
  fullRefundHoursBefore: number;
  lateRefundPercent: number;
  /** Check-in opens this many minutes before the start (and closes at the end). */
  checkInOpensMinutesBefore: number;
  /** Check-out is possible until this many minutes after the end. */
  checkOutGraceMinutes: number;
  /** At most this many photos per problem report. */
  incidentMaxImages: number;
  /** App reminders (the web shows them as a hint only). */
  reminderMinutesBeforeStart: number;
  reminderMinutesBeforeEnd: number[];
}

/** studio-service's studio rules (GET /api/studios/rules, `bcube.studio.rules.*`). */
export interface StudioRules {
  /** How many images a cube has; the first is the preview. */
  imageCount: number;
}

/**
 * The backend's rules, loaded once at startup (see app.config.ts) so forms and pickers read them
 * synchronously. The web keeps no copy of them; until they are loaded (or if loading failed) the
 * values are null and booking/studio forms say so instead of guessing.
 */
@Injectable({ providedIn: 'root' })
export class RulesService {
  private readonly http = inject(HttpClient);

  booking: BookingRules | null = null;
  studio: StudioRules | null = null;

  load(): Observable<void> {
    return forkJoin({
      booking: this.fetch<BookingRules>(environment.bookingApiUrl + '/rules'),
      studio: this.fetch<StudioRules>(environment.studioApiUrl + '/rules')
    }).pipe(
      tap(({ booking, studio }) => {
        this.booking = booking;
        this.studio = studio;
      }),
      map(() => undefined)
    );
  }

  /** Percent of a paid booking refunded when it is cancelled now, or null without rules. */
  refundPercent(start: Date, now: Date = new Date()): number | null {
    const rules = this.booking;
    if (!rules) return null;
    const hours = Math.floor((start.getTime() - now.getTime()) / 3_600_000);
    return hours >= rules.fullRefundHoursBefore ? 100 : rules.lateRefundPercent;
  }

  /** The last bookable day: today plus the horizon (same day, clamped to the month's end like Java's plusMonths). */
  lastBookableDay(today: Date = new Date()): Date | null {
    const rules = this.booking;
    if (!rules) return null;
    const target = new Date(today.getFullYear(), today.getMonth() + rules.bookingHorizonMonths, 1);
    const lastOfMonth = new Date(target.getFullYear(), target.getMonth() + 1, 0).getDate();
    target.setDate(Math.min(today.getDate(), lastOfMonth));
    return target;
  }

  private fetch<T>(url: string): Observable<T | null> {
    return this.http.get<ApiResponse<T>>(url).pipe(
      map(response => response.data),
      catchError(() => of(null))
    );
  }
}
