import { TestBed } from '@angular/core/testing';

import { MOBILE_MAX_WIDTH, ViewportService } from './viewport.service';

describe('ViewportService', () => {
  let listener: ((event: { matches: boolean }) => void) | undefined;
  let matches: boolean;
  let queried: string | undefined;

  beforeEach(() => {
    matches = false;
    listener = undefined;
    queried = undefined;
    spyOn(window, 'matchMedia').and.callFake(((query: string) => {
      queried = query;
      return {
        get matches() { return matches; },
        addEventListener: (_: string, callback: (event: { matches: boolean }) => void) => { listener = callback; }
      } as unknown as MediaQueryList;
    }) as typeof window.matchMedia);
  });

  it('asks for the phone breakpoint the stylesheets use', () => {
    TestBed.inject(ViewportService);
    expect(queried).toBe(`(max-width: ${MOBILE_MAX_WIDTH}px)`);
  });

  it('starts with what the browser says', () => {
    matches = true;
    expect(TestBed.inject(ViewportService).isMobile()).toBeTrue();
  });

  it('follows the window across the breakpoint', () => {
    const service = TestBed.inject(ViewportService);
    expect(service.isMobile()).toBeFalse();
    listener?.({ matches: true });
    expect(service.isMobile()).toBeTrue();
    listener?.({ matches: false });
    expect(service.isMobile()).toBeFalse();
  });
});
