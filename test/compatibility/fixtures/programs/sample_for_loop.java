class Launcher {
	public static void main(String[] args) {
		System.out.println("Starting For-Loop...");
		for (int i = 0; i < 10; i = i+1) {
			if (i%2 == 0) {
			System.out.println("Even: "+i);
	} else {
			System.out.println("Odd: "+i);
	}
		}
		System.out.println("Finished For-Loop!");
	}
}
