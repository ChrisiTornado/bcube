import { Pipe, PipeTransform } from '@angular/core';
import { PATTERNS } from './validation-patterns';

@Pipe({ name: 'markdown' })
export class MarkdownPipe implements PipeTransform {
  transform(markdown: string | null | undefined): string {
    if (!markdown) {
      return '';
    }

    const escaped = markdown
      .replace(PATTERNS.htmlAmpersand, '&amp;')
      .replace(PATTERNS.htmlLessThan, '&lt;')
      .replace(PATTERNS.htmlGreaterThan, '&gt;');

    const lines = escaped.split(PATTERNS.lineBreak);
    const blocks: string[] = [];
    let paragraph: string[] = [];
    let listItems: string[] = [];

    const flushParagraph = () => {
      if (!paragraph.length) return;
      blocks.push(`<p>${this.inlineMarkdown(paragraph.join('<br>'))}</p>`);
      paragraph = [];
    };

    const flushList = () => {
      if (!listItems.length) return;
      blocks.push(`<ul>${listItems.map(item => `<li>${this.inlineMarkdown(item)}</li>`).join('')}</ul>`);
      listItems = [];
    };

    for (const rawLine of lines) {
      const line = rawLine.trim();

      if (!line) {
        flushParagraph();
        flushList();
        continue;
      }

      if (PATTERNS.markdownListItem.test(line)) {
        flushParagraph();
        listItems.push(line.replace(PATTERNS.markdownListItem, ''));
        continue;
      }

      flushList();
      paragraph.push(line);
    }

    flushParagraph();
    flushList();

    return blocks.join('');
  }

  private inlineMarkdown(text: string): string {
    for (const bold of PATTERNS.markdownBold) text = text.replace(bold, '<strong>$1</strong>');
    for (const italic of PATTERNS.markdownItalic) text = text.replace(italic, '<em>$1</em>');
    return text;
  }
}
