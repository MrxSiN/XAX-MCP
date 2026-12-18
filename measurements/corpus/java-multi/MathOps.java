/** Integer helpers shared by the tools; every result wraps like a 32-bit machine word. */
public final class MathOps {
    private MathOps() {}

    /** Sum of 0 .. n-1. */
    public static int sum(int n) {
        int acc = 0;
        for (int i = 0; i < n; i++) {
            acc += i;
        }
        return acc;
    }

    /** The scaled score: three times x plus the base offset 2. */
    public static int scale(int x) {
        return x * 3 + 2;
    }

    public static int square(int x) {
        return x * x;
    }

    public static int cube(int x) {
        return x * x * x;
    }

    /** Integer mean of a and b, rounding toward zero. */
    public static int average(int a, int b) {
        return (a + b) / 2;
    }

    public static int absDiff(int a, int b) {
        return a < b ? b - a : a - b;
    }

    public static int max(int a, int b) {
        return a < b ? b : a;
    }

    public static int min(int a, int b) {
        return a < b ? a : b;
    }
}
