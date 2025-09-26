#import <Foundation/Foundation.h>
#include <stdio.h>
#include <string.h>
#include <stdlib.h>

#import "simulator.h"

int main(int argc, char *argv[], char *envp[]) {
	@autoreleasepool {
		// AutoC click x y, AutoC swipe x1 y1 x2 y2
		if (argc == 4 && strcmp(argv[1], "click") == 0) {
			int x = atoi(argv[2]);
			int y = atoi(argv[3]);
			printf("click %d %d\n", x, y);

			struct CGPoint point = {x, y};
			tap(point, 0);
		} else if (argc == 6 && strcmp(argv[1], "swipe") == 0) {
			int x1 = atoi(argv[2]);
			int y1 = atoi(argv[3]);
			int x2 = atoi(argv[4]);
			int y2 = atoi(argv[5]);
			printf("swipe %d %d %d %d\n", x1, y1, x2, y2);

			struct CGPoint point1 = {x1, y1};
			struct CGPoint point2 = {x2, y2};
			// void swipe(struct CGPoint point1, struct CGPoint point2, int fingerId, int duration)
			swipe(point1, point2, 0, 1);	
		} else {
			// printf help ,subcommand include "click","swipe"
			printf("help: AutoC click x y, AutoC swipe x1 y1 x2 y2\n");
			return 1;
		}


		
		return 0;
	}
}
