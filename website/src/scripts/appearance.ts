const root = document.documentElement;
const inputs = Array.from(document.querySelectorAll<HTMLInputElement>('[data-appearance]'));

function check(value: string) {
  for (const input of inputs) input.checked = input.value === value;
}

if (root.style.colorScheme) check(root.style.colorScheme);

for (const input of inputs) {
  input.addEventListener('change', () => {
    root.style.colorScheme = input.value;
    check(input.value);
    try {
      localStorage.setItem('appearance', input.value);
    } catch {
      return;
    }
  });
}
export {};
