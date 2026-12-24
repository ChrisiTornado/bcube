import { Confirmation } from 'primeng/api';

/** The one "Abmelden?" dialog, for customers and admins. */
export function logoutConfirmation(accept: () => void): Confirmation {
  return {
    header: $localize`Abmelden`,
    message: $localize`Du wirst auf allen Geräten abgemeldet, auf denen du angemeldet bist.`,
    icon: 'pi pi-sign-out',
    acceptLabel: $localize`Abmelden`,
    acceptIcon: 'pi pi-sign-out',
    rejectLabel: $localize`Abbrechen`,
    rejectIcon: 'pi pi-times',
    rejectButtonStyleClass: 'p-button-outlined',
    accept
  };
}
