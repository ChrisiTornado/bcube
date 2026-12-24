import { ChangeDetectionStrategy, Component, computed, inject, input } from '@angular/core';
import { toSignal } from '@angular/core/rxjs-interop';
import { NavigationEnd, Router, RouterLink } from '@angular/router';
import { filter, map } from 'rxjs/operators';
import { PATTERNS } from '@shared/util/validation-patterns';

export interface NavItem {
  label: string;
  icon: string;
  /** Leave out for an entry that has no page yet - it renders disabled. */
  path?: string;
  /** URL segments that keep this entry highlighted, including its sub pages. */
  match?: string[];
  /** A count shown on the entry (open incidents); 0 or unset shows nothing. */
  badge?: number;
  /** Only shown in the phone tab bar (the desktop header covers it differently). */
  mobileOnly?: boolean;
}

/**
 * The one app navigation. "top" is a centred pill in the header that turns into a bottom tab bar on
 * phones; "side" is the admin sidebar. Extra entries without a page (e.g. logout) are projected
 * as buttons with class "nav-entry".
 */
@Component({
  selector: 'app-main-nav',
  imports: [RouterLink],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './main-nav.component.html',
  styleUrl: './main-nav.component.css',
  host: { '[class]': 'variant()' }
})
export class MainNavComponent {
  readonly items = input.required<NavItem[]>();
  readonly variant = input<'top' | 'side'>('top');

  private readonly router = inject(Router);

  private readonly url = toSignal(
    this.router.events.pipe(
      filter((event): event is NavigationEnd => event instanceof NavigationEnd),
      map(event => event.urlAfterRedirects)
    ),
    { initialValue: this.router.url }
  );

  private readonly segments = computed(() => this.url().split(PATTERNS.queryOrHash)[0].split('/'));

  isActive(item: NavItem): boolean {
    return !!item.match?.some(segment => this.segments().includes(segment));
  }
}
