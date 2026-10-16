"""share.bat: makes a self-signed HTTPS certificate once (cert/), and prints the addresses to open.

Browsers only allow the microphone over HTTPS. A self-signed certificate shows a warning
the first time: choose Advanced -> Proceed. That is expected on your own Wi-Fi.
"""
import datetime
import socket
from pathlib import Path

from cryptography import x509
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import rsa
from cryptography.x509.oid import NameOID

folder = Path(__file__).parent / 'cert'
if not (folder / 'cert.pem').exists():
    folder.mkdir(exist_ok=True)
    key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
    name = x509.Name([x509.NameAttribute(NameOID.COMMON_NAME, 'ZaraiLink Voice Studio')])
    now = datetime.datetime.now(datetime.timezone.utc)
    cert = (x509.CertificateBuilder().subject_name(name).issuer_name(name).public_key(key.public_key())
            .serial_number(x509.random_serial_number()).not_valid_before(now)
            .not_valid_after(now + datetime.timedelta(days=365)).sign(key, hashes.SHA256()))
    (folder / 'key.pem').write_bytes(key.private_bytes(
        serialization.Encoding.PEM, serialization.PrivateFormat.TraditionalOpenSSL, serialization.NoEncryption()))
    (folder / 'cert.pem').write_bytes(cert.public_bytes(serialization.Encoding.PEM))

print('\nOpen on phones and partner laptops (same Wi-Fi or hotspot):')
for ip in sorted(set(socket.gethostbyname_ex(socket.gethostname())[2])):
    if not ip.startswith('127.'):
        print(f'    https://{ip}:8443/studio      recording page: https://{ip}:8443/record')
print('First visit: the browser warns about the certificate -> Advanced -> Proceed.')
print('Then it asks for a password: any user name, and the team code.\n')
