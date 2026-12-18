// The kitchen paw belongs to the player's cat, in its selected coat. Its shoulder
// slides along the bottom edge toward wherever the paw reaches, so the arm leans in
// instead of stretching across the whole screen from one fixed corner.
float kitchenShoulderX=1190;int kitchenShoulderFrame=-1;
final float KITCHEN_SHOULDER_Y=800,KITCHEN_PAW_SIZE=.62;
float kitchenShoulder(float tipX){
  float target=constrain(tipX+270,430,1290);
  if(!liveFrame()){kitchenShoulderX=target;return target;}
  if(kitchenShoulderFrame!=frameCount){kitchenShoulderFrame=frameCount;kitchenShoulderX=approach(kitchenShoulderX,target,9,frameDt());}
  return kitchenShoulderX;
}
// A utensil held by its handle. Every supplied utensil is drawn diagonally with the
// handle at the top right and the working end at the bottom left, so (tipX, tipY) is
// where the blade, bowl, tines or bristles touch the food. Tools are drawn at a size
// that matches the paw instead of shrinking under it.
final float HELD_TOOL_W=76,HELD_TOOL_H=138;
void drawPawWithTool(String id,float tipX,float tipY,float angle){
  float hx=HELD_TOOL_W*.5,hy=-HELD_TOOL_H*.7;
  float gx=tipX+cos(angle)*hx-sin(angle)*hy,gy=tipY+sin(angle)*hx+cos(angle)*hy;
  drawKitchenRightHand(gx,gy+10);
  pushStyle();pushMatrix();translate(tipX,tipY);rotate(angle);
  drawKitchenObject(id,-HELD_TOOL_W*.25,-HELD_TOOL_H*.9,HELD_TOOL_W,HELD_TOOL_H);popMatrix();popStyle();
  drawKitchenGripFront(gx,gy+10);
}
void drawKitchenRightHand(float x,float y){
  float tipX=constrain(x,60,1220),tipY=constrain(y,140,650);
  drawPawBack(1,tipX,tipY,kitchenShoulder(tipX),KITCHEN_SHOULDER_Y,KITCHEN_PAW_SIZE);
}
void drawKitchenGripFront(float x,float y){float tipX=constrain(x,60,1220);drawPawGripFront(1,tipX,constrain(y,140,650),kitchenShoulder(tipX),KITCHEN_SHOULDER_Y,KITCHEN_PAW_SIZE);}
void drawKitchenHeldPaw(float x,float y,PImage art,float w,float h,boolean front){drawHeldPaw(1,x,y,kitchenShoulder(x),KITCHEN_SHOULDER_Y,KITCHEN_PAW_SIZE,art,w,h,front);}
