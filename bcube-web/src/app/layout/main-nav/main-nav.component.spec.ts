import { TestBed } from '@angular/core/testing';
import { Router, provideRouter } from '@angular/router';
import { Component } from '@angular/core';

import { MainNavComponent } from './main-nav.component';

@Component({ template: '' })
class DummyComponent {}

describe('MainNavComponent', () => {
  const bookings = { label: 'Buchungen', icon: 'pi pi-folder-open', path: '/calendar', match: ['calendar', 'booking-details'] };

  beforeEach(() => {
    TestBed.configureTestingModule({
      imports: [MainNavComponent],
      providers: [provideRouter([{ path: '**', component: DummyComponent }])]
    });
  });

  async function activeAt(url: string): Promise<boolean> {
    const fixture = TestBed.createComponent(MainNavComponent);
    fixture.componentRef.setInput('items', [bookings]);
    await TestBed.inject(Router).navigateByUrl(url);
    return fixture.componentInstance.isActive(bookings);
  }

  it('keeps an entry highlighted on its sub pages', async () => {
    expect(await activeAt('/booking-details/4?from=mail')).toBeTrue();
  });

  it('does not highlight an entry on other pages', async () => {
    expect(await activeAt('/studios?q=calendar')).toBeFalse();
  });
});
