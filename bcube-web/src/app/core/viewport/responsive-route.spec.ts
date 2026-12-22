import { ResponsiveViewComponent } from './responsive-view.component';
import { responsiveRoute } from './responsive-route';
import { RESPONSIVE_VIEWS, ResponsiveViews } from './responsive-views';

describe('responsiveRoute', () => {
  const views: ResponsiveViews = {
    desktop: async () => class {},
    mobile: async () => class {}
  };

  it('routes to the responsive host and carries the views as route data', () => {
    const route = responsiveRoute(views);
    expect((route.loadComponent as () => unknown)()).toBe(ResponsiveViewComponent);
    expect(route.data?.[RESPONSIVE_VIEWS]).toBe(views);
  });

  it('keeps the route own data next to the views', () => {
    const route = responsiveRoute(views, { section: 'address' });
    expect(route.data).toEqual({ section: 'address', [RESPONSIVE_VIEWS]: views });
  });
});
