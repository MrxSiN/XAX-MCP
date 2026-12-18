public class Main {
    static int sum(int n) {
        int acc = 0;
        for (int i = 0; i < n; i++) {
            acc += i;
        }
        return acc;
    }

    static int scale(int x) {
        return x * 3 + 2;
    }

    static int clamp(int x) {
        int limit = 200;
        return x < limit ? x : limit;
    }

    public static void main(String[] args) {
        System.exit(clamp(scale(sum(10))));
    }
}
