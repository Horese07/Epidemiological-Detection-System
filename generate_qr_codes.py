import pandas as pd
import qrcode
import os

# Load the CSV file
df = pd.read_csv('data-1763326601152.csv')

# Create output directory for QR codes
output_dir = 'qr_codes'
os.makedirs(output_dir, exist_ok=True)

# Generate QR code for each contact
for _, row in df.iterrows():
    contact_id = row['contact_id']
    # You can customize the data encoded in the QR code as needed
    qr_data = row.to_json()
    img = qrcode.make(qr_data)
    img.save(os.path.join(output_dir, f'{contact_id}.png'))

print(f"QR codes generated in the '{output_dir}' directory.")