class Launcher {
	public static void main(String[] args) {
		int x = 1;
		System.out.println(factorial(10));
		System.out.println(half(5.0));
		System.out.println(isEven(4));
		System.out.println(repeat("ab", 3));
		System.out.println(factorial(factorial(3)));
		scoped();
		System.out.println(x);
	}

	static int factorial(int n) {
		if (n <= 1) {
			return 1;
	} else {

	}
		return n*factorial(n-1);
	}

	static double half(double x) {
		return x/2;
	}

	static boolean isEven(int n) {
		return n%2 == 0;
	}

	static String repeat(String text, int times) {
		String result = "";
		for (int i = 0; i < 3; i = i+1) {
			if (i < times) {
			result = ""+result+text;
	} else {

	}
		}
		return result;
	}

	static void scoped() {
		int x = 99;
		System.out.println(x);
	}
}