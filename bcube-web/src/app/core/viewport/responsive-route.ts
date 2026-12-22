import { Route } from '@angular/router';
import { ResponsiveViewComponent } from './responsive-view.component';
import { RESPONSIVE_VIEWS, ResponsiveViews } from './responsive-views';

/**
 * A route with a desktop and a phone view of the same page. Spread it into the route:
 *
 * ```ts
 * {
 *   path: 'studios',
 *   ...responsiveRoute({
 *     desktop: () => import('@features/studios/studios-view/studios-view.component').then(m => m.StudiosViewComponent),
 *     mobile: () => import('@features/studios/studios-view/studios-view.mobile.component').then(m => m.StudiosViewMobileComponent)
 *   })
 * }
 * ```
 *
 * Both views are plain routed components: same route params, data, guards and services. The
 * phone view extends the desktop class (logic once, template and styles per layout), so a
 * change of behaviour never has to be made twice. `data` is the route's own data, as usual.
 */
export function responsiveRoute(
  views: ResponsiveViews,
  data: Record<string, unknown> = {}
): Pick<Route, 'loadComponent' | 'data'> {
  return {
    loadComponent: () => ResponsiveViewComponent,
    data: { ...data, [RESPONSIVE_VIEWS]: views }
  };
}
