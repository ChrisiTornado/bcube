import { DOCUMENT } from '@angular/common';
import { Directive, ElementRef, OnDestroy, inject } from '@angular/core';

/** How far the finger has to travel for a reload, in px. */
const THRESHOLD = 90;

/** Places where dragging down means something else. */
const OWN_GESTURE = '.mapboxgl-map, canvas, dialog, input[type="range"]';

/**
 * Pull-to-refresh for the scroll area of a phone shell. The browser's own gesture only works when
 * the document scrolls, but here it is .page-content that does. Pulling down from the very top and
 * letting go reloads the page; going back up before letting go cancels.
 */
@Directive({ selector: '[appPullToRefresh]' })
export class PullToRefreshDirective implements OnDestroy {
  private readonly host: HTMLElement = inject(ElementRef).nativeElement;
  private readonly document = inject(DOCUMENT);
  private readonly indicator = this.document.createElement('div');

  private start: { x: number; y: number } | null = null;
  private pulled = 0;

  private readonly listeners: [string, (event: TouchEvent) => void][] = [
    ['touchstart', event => this.begin(event)],
    ['touchmove', event => this.move(event)],
    ['touchend', () => this.end()],
    ['touchcancel', () => this.reset()]
  ];

  constructor() {
    this.indicator.className = 'pull-indicator';
    this.indicator.setAttribute('aria-hidden', 'true');
    this.indicator.innerHTML = '<i class="pi pi-refresh"></i>';
    this.document.body.appendChild(this.indicator);
    for (const [type, listener] of this.listeners) {
      this.host.addEventListener(type, listener as EventListener, { passive: true });
    }
  }

  ngOnDestroy(): void {
    for (const [type, listener] of this.listeners) {
      this.host.removeEventListener(type, listener as EventListener);
    }
    this.indicator.remove();
  }

  reload(): void {
    this.document.defaultView?.location.reload();
  }

  private begin(event: TouchEvent): void {
    this.reset();
    if (event.touches.length !== 1 || !this.atTop(event.target as Element)) return;
    this.start = { x: event.touches[0].clientX, y: event.touches[0].clientY };
  }

  private move(event: TouchEvent): void {
    if (!this.start) return;
    const dx = event.touches[0].clientX - this.start.x;
    const dy = event.touches[0].clientY - this.start.y;
    // A second finger or a sideways swipe (galleries, chips) is not a pull.
    if (event.touches.length !== 1 || (this.pulled === 0 && Math.abs(dx) > Math.abs(dy))) {
      this.reset();
      return;
    }
    this.pulled = Math.max(0, dy);
    const progress = Math.min(1, this.pulled / THRESHOLD);
    this.indicator.style.setProperty('--pull', String(progress));
    this.indicator.classList.toggle('ready', progress === 1);
  }

  private end(): void {
    const reload = this.pulled >= THRESHOLD;
    this.reset();
    if (reload) this.reload();
  }

  private reset(): void {
    this.start = null;
    this.pulled = 0;
    this.indicator.style.removeProperty('--pull');
    this.indicator.classList.remove('ready');
  }

  /** Nothing between the touched element and the scroll area is scrolled down. */
  private atTop(target: Element): boolean {
    if (target.closest(OWN_GESTURE)) return false;
    for (let element: Element | null = target; element; element = element.parentElement) {
      if (element.scrollTop > 0) return false;
      if (element === this.host) break;
    }
    return true;
  }
}
