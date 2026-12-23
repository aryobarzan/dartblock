class Launcher {
	public static void main(String[] args) {
		int i = 5;
		String text = "ab";
		System.out.println(""+1+2);
		System.out.println(""+i+i+"x");
		System.out.println("r: "+(5-2));
		System.out.println((1+2)*(5-3));
		System.out.println(5-(-3));
		System.out.println(-4);
		String number = ""+(1+2);
		System.out.println(""+number+4);
		String empty = "";
		System.out.println(empty+"|");
		System.out.println("C:\\new \"q\"\ttab");
		System.out.println((double) Math.max(3, 8));
		System.out.println("m"+(double) Math.max(3, 8));
		System.out.println((double) Math.max(3, 7)/2);
		System.out.println(2*(double) Math.abs(-4));
		int r = (int) Math.round(2.6);
		System.out.println(r);
		Math.round(2.6);
		"a".toUpperCase();
		System.out.println((""+text+i).toUpperCase());
		System.out.println((""+5).toLowerCase()+1+2);
		System.out.println((text+"cd").substring(1, 3));
		System.out.println(text.equals("a"+"b"));
		System.out.println(!(""+text+1).equals("ab1"));
		System.out.println("eq "+("5".equals(5)));
		System.out.println((text.equals("ab")) && (true == text.contains("b")));
		System.out.println(yes(3 >= 2));
		int k = 0;
		for (; k < 2; k = k+1) {
			System.out.println(k);
		}
	}

	static boolean yes(boolean x) {
		return x;
	}
}