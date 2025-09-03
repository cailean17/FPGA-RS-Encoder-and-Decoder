import reedsolo as rs

# Initialize tables using the prime polynomial 0x11D
rs.init_tables(0x11D)

# Define the parameters for the RS code
n = 255  # Total length of the message + ECC
nsym = 32  # Length of the ECC (error-correcting code)
msg_len = n - nsym  # Length of the message (255 - 32)

# Create a sample message (here we use a simple byte sequence)
msg = bytes(range(1, msg_len + 1))

# Encode the message
# Precompute the generator polynomial
gen = rs.rs_generator_poly_all(n)

# Encode the message (we pass the generator for the RS(255,223) with 32 parity bytes)
mesecc = rs.rs_encode_msg(msg, nsym, gen=gen[nsym])

# Introduce errors by flipping some bits (e.g., at positions 100 and 200)
mesecc = bytearray(mesecc)
mesecc[100] ^= 0x55  # Flip bits at index 100
mesecc[200] ^= 0x55  # Flip bits at index 200

# Manually calculate the syndromes
log_table = rs.gf_log
exp_table = rs.gf_exp

reversed_mesecc = mesecc[::-1]

# Number of syndromes to compute (t = 32 for RS(255,223))
n_syndromes = nsym
syndromes = [0] * n_syndromes

# Manually compute syndromes
for j, rj in enumerate(reversed_mesecc[:256]):  # up to full RS_N if needed
    if rj == 0:
        continue
    log_rj = log_table[rj]
    for i in range(n_syndromes):
        power = (log_rj + ((i + 1) * j)) % 255
        syndromes[i] ^= exp_table[power]

# Display the syndromes (in binary, decimal, and hexadecimal)
for idx, s in enumerate(syndromes, 1):  
    print(f"S{idx:02d}:   {s:09b}  {s:3d}    (0x{s:02X})")

# Now, let's decode and correct the errors in the message using reedsolo's function
# We use rs_correct_msg to correct errors
rmes, recc, errata_pos, err_loc = rs.rs_correct_msg(mesecc, nsym)

# Print the decoded message (should be the same as the original msg)
print(f"Decoded message: {rmes}")

# Print the error positions (this should show where the errors were corrected)
print(f"Error positions: {errata_pos}")

# Optionally, you can display the ECC code (this is what was added to the message during encoding)
print(f"Error-correcting code: {recc}")
print(f"Error-locator polnomial: {err_loc}")
