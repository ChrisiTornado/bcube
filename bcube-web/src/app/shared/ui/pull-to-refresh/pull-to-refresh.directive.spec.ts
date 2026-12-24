import { Component } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { By } from '@angular/platform-browser';
import { PullToRefreshDirective } from './pull-to-refresh.directive';

@Component({
  imports: [PullToRefreshDirective],
  template: '<main appPullToRefresh style="display:block;height:100px;overflow:auto"><div style="height:500px">x</div></main>'
})
class HostComponent {}

describe('PullToRefreshDirective', () => {
  let main: HTMLElement;
  let reload: jasmine.Spy;

  beforeEach(() => {
    const fixture = TestBed.createComponent(HostComponent);
    fixture.detectChanges();
    const found = fixture.debugElement.query(By.directive(PullToRefreshDirective));
    main = found.nativeElement;
    reload = spyOn(found.injector.get(PullToRefreshDirective), 'reload');
  });

  function touch(type: string, x: number, y: number): void {
    const target = main.firstElementChild!;
    const point = new Touch({ identifier: 1, target, clientX: x, clientY: y });
    target.dispatchEvent(new TouchEvent(type, { bubbles: true, touches: type === 'touchend' ? [] : [point] }));
  }

  function drag(dx: number, ...ys: number[]): void {
    touch('touchstart', 0, 0);
    ys.forEach(y => touch('touchmove', dx, y));
    touch('touchend', dx, ys[ys.length - 1]);
  }

  it('reloads after a long pull from the top', () => {
    drag(0, 40, 120);
    expect(reload).toHaveBeenCalledTimes(1);
  });

  it('ignores a short pull and one that is taken back', () => {
    drag(0, 50);
    drag(0, 120, 20);
    expect(reload).not.toHaveBeenCalled();
  });

  it('ignores a pull further down the page', () => {
    main.scrollTop = 50;
    drag(0, 120);
    expect(reload).not.toHaveBeenCalled();
  });

  it('ignores a sideways swipe', () => {
    drag(200, 100);
    expect(reload).not.toHaveBeenCalled();
  });
});
