import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';

import { LandingComponent } from './landing.component';

describe('LandingComponent', () => {
  it('links every partner once, in the logo grid', () => {
    TestBed.configureTestingModule({ imports: [LandingComponent], providers: [provideRouter([])] });

    const fixture = TestBed.createComponent(LandingComponent);
    fixture.detectChanges();
    const page: HTMLElement = fixture.nativeElement;
    const count = fixture.componentInstance.partners.length;

    expect(page.querySelectorAll('.partners a').length).toBe(count);
    expect(page.querySelectorAll('footer a[target="_blank"]').length).toBe(0);
  });
});
