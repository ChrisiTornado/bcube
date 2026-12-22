import { Injectable, signal } from '@angular/core';

/**
 * Widest viewport that gets the phone layout. The same 800px the stylesheets use for the bottom
 * tab bar (see main-nav.component.css, user-shell.component.css), so CSS and component choice
 * flip together.
 */
export const MOBILE_MAX_WIDTH = 800;

/**
 * Whether the page is shown on a phone-sized viewport. One media query for the whole app: the
 * responsive router (see responsive-route.ts) and any component that needs to know read the
 * signal instead of each listening to the window.
 */
@Injectable({ providedIn: 'root' })
export class ViewportService {
  private readonly query =
    typeof matchMedia === 'function' ? matchMedia(`(max-width: ${MOBILE_MAX_WIDTH}px)`) : null;

  private readonly mobile = signal(this.query?.matches ?? false);

  /** True on phones (and narrow browser windows); follows rotation and resizing live. */
  readonly isMobile = this.mobile.asReadonly();

  constructor() {
    // A root service lives as long as the page, so the listener is never removed.
    this.query?.addEventListener('change', event => this.mobile.set(event.matches));
  }
}
