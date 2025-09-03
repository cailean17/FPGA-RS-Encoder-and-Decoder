primitive_poly = 0x11D
rs_N = 255

# Build log and antilog tables
antilog_table = [0]*512
log_table = [0]*256

element = 1
for i in range(255):
    antilog_table[i] = element
    log_table[element] = i
    element <<= 1
    if element & 0x100:
        element ^= primitive_poly
antilog_table[255:] = antilog_table[:255]

sigma =  [81, 105, 1]

def gf_mul(a, b):
    if a == 0 or b == 0:
        return 0
    return antilog_table[(log_table[a] + log_table[b]) % 255]

error_positions = []

for i in range(rs_N):
    val = 0
    for j, coeff in enumerate(sigma):
        if coeff != 0:
            power_exp = (255 - (i * j) % 255) % 255
            val ^= gf_mul(coeff, antilog_table[power_exp])
    if val == 0:
        error_positions.append(i)

print("Error positions (0-based):", error_positions)
