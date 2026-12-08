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
    // The footer links out to social media only, never to a partner a second time.
    const footerLinks = Array.from(page.querySelectorAll<HTMLAnchorElement>('footer a[target="_blank"]')).map(a => a.href);
    expect(footerLinks.length).toBe(fixture.componentInstance.socials.length);
    const partnerUrls = fixture.componentInstance.partners.map(partner => partner.url);
    expect(footerLinks.some(url => partnerUrls.includes(url))).toBeFalse();
  });

  it('shows the four founders; without a photo, the initials', () => {
    TestBed.configureTestingModule({ imports: [LandingComponent], providers: [provideRouter([])] });
    const fixture = TestBed.createComponent(LandingComponent);
    fixture.detectChanges();
    const page: HTMLElement = fixture.nativeElement;

    expect(page.querySelectorAll('.team .member').length).toBe(4);
    const fabien = fixture.componentInstance.team[0];
    fixture.componentInstance.photoMissing(fabien);
    fixture.detectChanges();
    expect(page.querySelector('.team .initials')?.textContent?.trim()).toBe('FD');
    expect(page.querySelectorAll('.team img.avatar').length).toBe(3);
  });

  it('labels every social icon for screen readers', () => {
    TestBed.configureTestingModule({ imports: [LandingComponent], providers: [provideRouter([])] });
    const fixture = TestBed.createComponent(LandingComponent);
    fixture.detectChanges();
    const icons = Array.from((fixture.nativeElement as HTMLElement).querySelectorAll('.socials a'));
    expect(icons.length).toBeGreaterThan(0);
    expect(icons.every(icon => !!icon.getAttribute('aria-label'))).toBeTrue();
  });
});
