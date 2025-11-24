from Crypto.Cipher import AES
from Crypto.Util.Padding import pad, unpad
from Crypto.Hash import SHA256
import base64
import os

SECRET_KEY = os.environ.get("AES_SECRET_KEY", "1234567890123456").encode()

def encrypt_data(data: str) -> str:
    cipher = AES.new(SECRET_KEY, AES.MODE_CBC)
    ct_bytes = cipher.encrypt(pad(data.encode(), AES.block_size))
    iv = base64.b64encode(cipher.iv).decode()
    ct = base64.b64encode(ct_bytes).decode()
    return f"{iv}:{ct}"

def decrypt_data(encrypted_data: str) -> str:
    iv, ct = encrypted_data.split(":")
    iv = base64.b64decode(iv)
    ct = base64.b64decode(ct)
    cipher = AES.new(SECRET_KEY, AES.MODE_CBC, iv)
    data = unpad(cipher.decrypt(ct), AES.block_size)
    return data.decode()


# --- AES-GCM helpers (authenticated encryption) ---
def encrypt_data_gcm(data: str) -> str:
    """Encrypt a UTF-8 string using AES-GCM. Returns iv_b64:ct_b64:tag_b64"""
    cipher = AES.new(SECRET_KEY, AES.MODE_GCM)
    ct_bytes, tag = cipher.encrypt_and_digest(data.encode())
    iv = base64.b64encode(cipher.nonce).decode()
    ct = base64.b64encode(ct_bytes).decode()
    tag_b64 = base64.b64encode(tag).decode()
    return f"{iv}:{ct}:{tag_b64}"


def decrypt_data_gcm(encrypted_data: str) -> str:
    """Decrypt a string produced by encrypt_data_gcm; expects iv_b64:ct_b64:tag_b64"""
    parts = encrypted_data.split(":")
    if len(parts) != 3:
        raise ValueError("Invalid encrypted payload for GCM (expected iv:ct:tag)")
    iv_b64, ct_b64, tag_b64 = parts
    nonce = base64.b64decode(iv_b64)
    ct = base64.b64decode(ct_b64)
    tag = base64.b64decode(tag_b64)
    cipher = AES.new(SECRET_KEY, AES.MODE_GCM, nonce=nonce)
    data = cipher.decrypt_and_verify(ct, tag)
    return data.decode()


def encrypt_data_with_uuid(data: str, uuid: str) -> str:
    """
    Encrypt data using a UUID as the encryption key.
    The UUID is hashed to create a 32-byte key for AES-256-GCM.
    
    Args:
        data: String to encrypt
        uuid: UUID to use as encryption key (bracelet ID)
    
    Returns:
        Encrypted string in format: iv_b64:ct_b64:tag_b64
    """
    # Derive a 32-byte key from the UUID using SHA-256
    key_hash = SHA256.new(uuid.encode()).digest()
    
    # Create AES-GCM cipher
    cipher = AES.new(key_hash, AES.MODE_GCM)
    ct_bytes, tag = cipher.encrypt_and_digest(data.encode())
    
    # Encode components
    iv = base64.b64encode(cipher.nonce).decode()
    ct = base64.b64encode(ct_bytes).decode()
    tag_b64 = base64.b64encode(tag).decode()
    
    return f"{iv}:{ct}:{tag_b64}"


def decrypt_data_with_uuid(encrypted_data: str, uuid: str) -> str:
    """
    Decrypt data that was encrypted using a UUID as the encryption key.
    
    Args:
        encrypted_data: Encrypted string in format: iv_b64:ct_b64:tag_b64
        uuid: UUID used for encryption (bracelet ID)
    
    Returns:
        Decrypted string
    
    Raises:
        ValueError: If decryption fails (wrong UUID or corrupted data)
    """
    parts = encrypted_data.split(":")
    if len(parts) != 3:
        raise ValueError("Invalid encrypted payload for GCM (expected iv:ct:tag)")
    
    iv_b64, ct_b64, tag_b64 = parts
    nonce = base64.b64decode(iv_b64)
    ct = base64.b64decode(ct_b64)
    tag = base64.b64decode(tag_b64)
    
    # Derive the same 32-byte key from the UUID
    key_hash = SHA256.new(uuid.encode()).digest()
    
    # Create AES-GCM cipher and decrypt
    cipher = AES.new(key_hash, AES.MODE_GCM, nonce=nonce)
    data = cipher.decrypt_and_verify(ct, tag)
    
    return data.decode()
