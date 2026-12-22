import { Type } from '@angular/core';

/** How a route finds its two views; lazy, so a phone never downloads the desktop page and vice versa. */
export interface ResponsiveViews {
  desktop: () => Promise<Type<unknown>>;
  mobile: () => Promise<Type<unknown>>;
}

/** Route data key the ResponsiveViewComponent reads its views from. */
export const RESPONSIVE_VIEWS = 'responsiveViews';
