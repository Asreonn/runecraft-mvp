// Optional CPU implementation of render_body_icons.gd::_post and
// render_structure_icons.gd::_post, before Godot's Lanczos resize.
// One 768 x 768 RGBA8 frame, no compositing with any external artwork.
#include <math.h>
#include <stdio.h>

enum { N = 768, R = 5 };
static unsigned char src[N][N][4], dst[N][N][4];
static float alpha[N][N];

static double clamp(double x) {
    return x < 0 ? 0 : x > 1 ? 1 : x;
}

static double outline(int x, int y) {
    if (alpha[y][x] >= 0.99) return 0;
    int left = x < R ? 0 : x - R;
    int right = x + R >= N ? N - 1 : x + R;
    int i = left;
    while (i <= right && alpha[y][i] <= 0.02) ++i;
    if (i > right) return 0;
    int d2 = R * R;
    for (int j = y < R ? 0 : y - R; j < N && j <= y + R; ++j) {
        for (i = left; i <= right; ++i) {
            if (alpha[j][i] <= 0.35) continue;
            int d = (i-x)*(i-x) + (j-y)*(j-y);
            if (d < d2) d2 = d;
        }
    }
    return clamp((5.0 - sqrt(d2)) / (5.0 - 3.4)) * 0.88;
}

int main(int argc, char **argv) {
    if (argc != 2) return 1;
    FILE *file = fopen(argv[1], "r+b");
    if (!file || fread(src, sizeof src, 1, file) != 1 || fgetc(file) != EOF) return 2;
    for (int y = 0; y < N; ++y)
        for (int x = 0; x < N; ++x)
            alpha[y][x] = (float)(src[y][x][3] / 255.0);
    const double rim[] = {0.063, 0.067, 0.102};
    for (int y = 0; y < N; ++y) {
        for (int x = 0; x < N; ++x) {
            double a = alpha[y][x], b = outline(x, y);
            double total = a + b * (1.0 - a);
            for (int k = 0; k < 3; ++k) {
                double c = clamp((src[y][x][k] / 255.0 - 0.5) * 1.05 + 0.5);
                double value = a > 0 ? (c*a + rim[k]*b*(1.0-a)) / total : rim[k];
                dst[y][x][k] = (unsigned char)round(clamp(value) * 255);
            }
            dst[y][x][3] = (unsigned char)round(clamp(total) * 255);
        }
    }
    rewind(file);
    if (fwrite(dst, sizeof dst, 1, file) != 1) return 3;
    return fclose(file) != 0;
}
