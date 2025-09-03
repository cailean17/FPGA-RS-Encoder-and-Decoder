PRIMITIVE_POLY = 0x11D
GF_SIZE = 256
GF_EXP_SIZE = 512

def gf_init():
    gf_exp = [0] * GF_EXP_SIZE
    gf_log = [0] * GF_SIZE
    x = 1
    for i in range(255):
        gf_exp[i] = x
        gf_log[x] = i
        x <<= 1
        if x & 0x100:
            x ^= PRIMITIVE_POLY
    for i in range(255, GF_EXP_SIZE):
        gf_exp[i] = gf_exp[i - 255]
    return gf_log, gf_exp

gf_log, gf_exp = gf_init()

def gf_mul(a, b):
    if a == 0 or b == 0:
        return 0
    return gf_exp[(gf_log[a] + gf_log[b]) % 255]

def gf_div(a, b):
    if b == 0:
        raise ZeroDivisionError("Division by zero in GF(256)")
    if a == 0:
        return 0
    return gf_exp[(gf_log[a] - gf_log[b]) % 255]

def gf_inverse(x):
    return gf_exp[255 - gf_log[x]]

def gf_poly_scale(p, x):
    return [gf_mul(coef, x) for coef in p]

def gf_poly_add(p, q):
    len_diff = len(p) - len(q)
    if len_diff > 0:
        q = [0]*len_diff + q
    elif len_diff < 0:
        p = [0]*(-len_diff) + p
    return [px ^ qx for px, qx in zip(p, q)]

import itertools

def berlekamp_massey(synd, nsym):
    err_loc = [1]
    old_loc = [1]

    synd_shift = max(0, len(synd) - nsym)

    for i in range(nsym):
        K = i + synd_shift

        delta = synd[K]
        for j in range(1, len(err_loc)):
            delta ^= gf_mul(err_loc[-(j+1)], synd[K - j])

        old_loc.append(0)

        if delta != 0:
            if len(old_loc) > len(err_loc):
                new_loc = gf_poly_scale(old_loc, delta)
                old_loc = gf_poly_scale(err_loc, gf_inverse(delta))
                err_loc = new_loc
            err_loc = gf_poly_add(err_loc, gf_poly_scale(old_loc, delta))

    err_loc = list(itertools.dropwhile(lambda x: x == 0, err_loc))
    errs = len(err_loc) - 1
    if errs * 2 > nsym:
        raise ValueError("Too many errors to correct")

    return err_loc

# Your syndromes
syndromes = [
    0x00, 0x51, 0xE8, 0xFE, 0xCC, 0xE3, 0x06,
    0x7C, 0x0D, 0x26, 0x70, 0x29, 0xD5, 0xFE, 0xFD,
    0xF5, 0x69, 0x6D, 0xA9, 0xA8, 0x8E, 0x15, 0xA8,
    0x01, 0xC6, 0xDB, 0x06, 0x45, 0x74, 0x68, 0xBA,
    0xC5
]

# Number of error correction symbols (often equal to length of syndromes)
nsym = len(syndromes)

error_locator_poly = berlekamp_massey(syndromes, nsym)

print("Error locator polynomial coefficients (lowest degree first):")
print(error_locator_poly)
