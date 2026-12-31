export const sampleSecret = 'Cabin Wi-Fi: pinecone-42. Spare key under the blue pot.';

let key: Promise<CryptoKey> | undefined;

/** Encrypts like the app's note store: AES-GCM as nonce, ciphertext and tag. Returns hex pairs. */
export async function seal(text: string): Promise<string> {
  key ??= crypto.subtle.generateKey({ name: 'AES-GCM', length: 256 }, false, ['encrypt']);
  const iv = crypto.getRandomValues(new Uint8Array(12));
  const body = await crypto.subtle.encrypt(
    { name: 'AES-GCM', iv },
    await key,
    new TextEncoder().encode(text),
  );
  return [...iv, ...new Uint8Array(body)]
    .map((byte) => byte.toString(16).padStart(2, '0'))
    .join(' ');
}
