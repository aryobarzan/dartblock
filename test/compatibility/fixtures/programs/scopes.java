class Launcher {
	public static void main(String[] args) {
		for (int i = 0; i < 2; i = i+1) {
			System.out.println(i);
		}
		for (int i = 0; i < 2; i = i+1) {
			System.out.println(i);
		}
		if (true) {
			int t = 1;
			System.out.println(t);
	} else {

	}
		if (true) {
			String t = "again";
			System.out.println(t);
	} else {

	}
		for (int i = 0; i < 3; i = i+1) {
			if (i >= 1) {
			int inner = i*10;
			System.out.println(inner);
	} else {

	}
		}
	}
}
