class Launcher {
	public static void main(String[] args) {
		System.out.println(java.util.concurrent.ThreadLocalRandom.current().nextInt(5, 6));
		System.out.println(Math.sqrt(9));
		System.out.println((double) Math.abs(-4));
		System.out.println(Math.pow(2, 10));
		System.out.println((int) Math.round(2.6));
		System.out.println((double) Math.min(3, 8));
		System.out.println((double) Math.max(3, 8));
		System.out.println("AbC".toLowerCase());
		System.out.println("AbC".toUpperCase());
		System.out.println("block".startsWith("bl"));
		System.out.println("block".endsWith("bl"));
		System.out.println("block".contains("loc"));
		System.out.println("block".substring(1, 3));
	}
}