class Launcher {
	public static void main(String[] args) {
		int myInitialNumber = 1;
		System.out.println(myInitialNumber);
		myInitialNumber = triple(myInitialNumber);
		System.out.println("Tripled: "+myInitialNumber);
	}

	static double triple(double number) {
		return number*3;
	}
}
