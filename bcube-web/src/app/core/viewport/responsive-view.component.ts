import { ChangeDetectionStrategy, Component, inject } from '@angular/core';
import { NgComponentOutlet } from '@angular/common';
import { toObservable, toSignal } from '@angular/core/rxjs-interop';
import { ActivatedRoute } from '@angular/router';
import { from, switchMap } from 'rxjs';
import { RESPONSIVE_VIEWS, ResponsiveViews } from './responsive-views';
import { ViewportService } from './viewport.service';

/**
 * The routed component of every {@link responsiveRoute}: renders the desktop or the phone view,
 * and swaps them when the window crosses the breakpoint (rotating a tablet, resizing a browser).
 * It adds no element of its own to the layout (`display: contents`), so a page's `:host` rules
 * (see _layout.scss) still apply to the page itself. The views are created in this component's
 * injector, so they see the same ActivatedRoute, params and data as any routed page.
 */
@Component({
  selector: 'app-responsive-view',
  imports: [NgComponentOutlet],
  template: `@if (view(); as component) { <ng-container *ngComponentOutlet="component" /> }`,
  styles: ':host { display: contents; }',
  // Not OnPush: the pages inside (many are not OnPush) change on HTTP responses and timers, and an
  // OnPush parent that nothing marked dirty would stop them from ever being redrawn.
  changeDetection: ChangeDetectionStrategy.Eager
})
export class ResponsiveViewComponent {
  private readonly views = inject(ActivatedRoute).snapshot.data[RESPONSIVE_VIEWS] as ResponsiveViews;

  protected readonly view = toSignal(
    toObservable(inject(ViewportService).isMobile).pipe(
      switchMap(mobile => from(mobile ? this.views.mobile() : this.views.desktop()))
    )
  );
}
