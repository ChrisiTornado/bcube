import { formatDuration, formatEuro, priceForMinutes } from './money.util';

describe('money.util', () => {
  it('prices a range at the hourly rate, to the cent', () => {
    expect(priceForMinutes(1500, 180)).toBe(4500);
    expect(priceForMinutes(1500, 45)).toBe(1125);
    expect(priceForMinutes(999, 15)).toBe(250);
  });

  it('formats euros and durations in German', () => {
    expect(formatEuro(4500)).toContain('45,00');
    expect(formatDuration(180)).toBe('3 Std.');
    expect(formatDuration(90)).toBe('1 Std. 30 Min.');
    expect(formatDuration(45)).toBe('45 Min.');
  });
});
