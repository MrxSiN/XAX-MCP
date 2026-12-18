/** Range limits applied to scores before they are reported. */
public final class Limits {
    private Limits() {}

    /** x, but never more than the limit 200. */
    public static int clamp(int x) {
        int limit = 200;
        return x < limit ? x : limit;
    }

    /** x, but never less than the floor 10. */
    public static int floor(int x) {
        int floor = 10;
        return x < floor ? floor : x;
    }

    /** 1 when lo <= x < hi, else 0. */
    public static int inRange(int x, int lo, int hi) {
        if (x < lo) {
            return 0;
        }
        return x < hi ? 1 : 0;
    }

    /** x reduced modulo the period 360. */
    public static int wrap(int x) {
        return x % 360;
    }
}
