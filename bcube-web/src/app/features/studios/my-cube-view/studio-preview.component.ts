import { ChangeDetectionStrategy, Component, input } from '@angular/core';

/**
 * LED lines of the strip, traced on assets/images/interior_2.jpg (1600 x 900 coordinates).
 * The strip's length is variable, so it covers every LED line visible in the room.
 */
const LED_PATHS = [
  // Ceiling: two main lines, two outer edges and the hexagon
  'M622 0 L802 270', 'M944 0 L944 262', 'M400 0 L716 277', 'M1116 0 L1020 267',
  'M804 66 L910 88 L914 142 L839 171 L756 159 L727 109 Z',
  // Under the desk and under the keyboard shelf
  'M735 553 L780 555', 'M990 558 L1035 562', 'M1072 581 L1272 770',
  // Floor edges
  'M723 674 L690 705', 'M575 808 L465 900', 'M1026 696 L1105 900',
  // Floor logo: outer hexagon and the "B"
  'M842 754 L920 780 L918 831 L812 850 L730 808 L752 765 Z',
  'M838 765 L868 774 L866 791 L826 799 L800 791 L803 773 Z',
  'M800 791 L786 818 L816 831 L860 825 L862 803 L826 799'
];

/**
 * The room with only the LED lines and their surroundings lit in the chosen colour; everything else
 * stays neutral. A mask-based INTERIM solution: once separate render passes exist (room without the
 * strip, and the strip's light alone), they replace the masks and inputs stay the same.
 */
@Component({
  selector: 'app-studio-preview',
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './studio-preview.component.html',
  styleUrl: './studio-preview.component.css'
})
export class StudioPreviewComponent {
  /** CSS colour of the strip. */
  readonly color = input.required<string>();
  /** 0 = strip off, 1 = full brightness. */
  readonly level = input.required<number>();
  /** How long a colour change takes; 0 makes it jump. */
  readonly fadeMs = input(200);

  readonly paths = LED_PATHS;
  readonly photo = 'assets/images/interior_2.jpg';
}
