import { ChangeDetectionStrategy, Component, signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { By } from '@angular/platform-browser';
import { ActivatedRoute } from '@angular/router';

import { ResponsiveViewComponent } from './responsive-view.component';
import { RESPONSIVE_VIEWS } from './responsive-views';
import { ViewportService } from './viewport.service';

@Component({ selector: 'app-test-desktop', template: 'desktop view' })
class DesktopView {}

@Component({ selector: 'app-test-mobile', template: 'mobile view' })
class MobileView {}

/** Like most pages: not OnPush, and its data arrives later (HTTP response, timer). */
@Component({ selector: 'app-test-loading', template: '{{ text }}', changeDetection: ChangeDetectionStrategy.Eager })
class LoadingView {
  text = 'loading';
}

describe('ResponsiveViewComponent', () => {
  const mobile = signal(false);
  let desktopLoads: number;
  let mobileLoads: number;

  beforeEach(async () => {
    mobile.set(false);
    desktopLoads = 0;
    mobileLoads = 0;
    await TestBed.configureTestingModule({
      imports: [ResponsiveViewComponent],
      providers: [
        { provide: ViewportService, useValue: { isMobile: mobile.asReadonly() } },
        {
          provide: ActivatedRoute,
          useValue: {
            snapshot: {
              data: {
                [RESPONSIVE_VIEWS]: {
                  desktop: async () => { desktopLoads++; return DesktopView; },
                  mobile: async () => { mobileLoads++; return MobileView; }
                }
              }
            }
          }
        }
      ]
    }).compileComponents();
  });

  async function render() {
    const fixture = TestBed.createComponent(ResponsiveViewComponent);
    fixture.detectChanges();
    await fixture.whenStable();
    fixture.detectChanges();
    return fixture;
  }

  it('shows the desktop view on a wide viewport and never loads the phone one', async () => {
    const fixture = await render();
    expect(fixture.nativeElement.textContent).toContain('desktop view');
    expect(desktopLoads).toBe(1);
    expect(mobileLoads).toBe(0);
  });

  it('shows the phone view on a narrow viewport', async () => {
    mobile.set(true);
    const fixture = await render();
    expect(fixture.nativeElement.textContent).toContain('mobile view');
    expect(desktopLoads).toBe(0);
  });

  it('redraws a page whose data arrives after it was shown (the host is no OnPush barrier)', async () => {
    TestBed.overrideProvider(ActivatedRoute, {
      useValue: { snapshot: { data: { [RESPONSIVE_VIEWS]: { desktop: async () => LoadingView, mobile: async () => LoadingView } } } }
    });
    const fixture = await render();
    expect(fixture.nativeElement.textContent).toContain('loading');

    fixture.debugElement.query(By.directive(LoadingView)).componentInstance.text = 'loaded';
    fixture.detectChanges();

    expect(fixture.nativeElement.textContent).toContain('loaded');
  });

  it('swaps the views when the viewport crosses the breakpoint', async () => {
    const fixture = await render();
    mobile.set(true);
    fixture.detectChanges();
    await fixture.whenStable();
    fixture.detectChanges();
    expect(fixture.nativeElement.textContent).toContain('mobile view');
    expect(fixture.nativeElement.textContent).not.toContain('desktop view');
  });
});
