// Reuse the cached right-paw art. Only the forearm length changes as it reaches.
void drawKitchenRightHand(float x,float y){
  float tipX=constrain(x,60,1220),tipY=constrain(y,140,650);
  drawPawBack(1,tipX,tipY,1190,790,.6);
}
void drawKitchenGripFront(float x,float y){drawPawGripFront(1,constrain(x,60,1220),constrain(y,140,650),1190,790,.6);}
void drawKitchenHeldPaw(float x,float y,PImage art,float w,float h,boolean front){drawHeldPaw(1,x,y,1190,790,.6,art,w,h,front);}
