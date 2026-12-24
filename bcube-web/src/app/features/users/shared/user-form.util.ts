import { FormBuilder, FormGroup, Validators } from '@angular/forms';
import { User } from '@models/user.model';
import { AppValidators } from '@shared/util/validators.util';

export function buildUserForm(fb: FormBuilder, user?: User): FormGroup {
  return fb.group({
    firstName: [user?.firstName ?? null, [Validators.required, AppValidators.name]],
    lastName: [user?.lastName ?? null, [Validators.required, AppValidators.name]],
    email: [user?.email ?? null, [Validators.required, AppValidators.email]],
    phone: [user?.phone ?? null, [Validators.required, AppValidators.phone]],
    isAdmin: [user?.isAdmin ?? false, Validators.required]
  });
}
